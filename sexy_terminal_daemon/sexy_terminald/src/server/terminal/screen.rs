use std::sync::Arc;

#[derive(Clone)]
pub struct ScreenSnapshot {
    pub revision: u64,
    pub screen: Arc<vt100::Screen>,
}

#[derive(Clone)]
pub enum ScreenUpdate {
    Patch(Arc<ScreenPatch>),
    Snapshot(ScreenSnapshot),
}

pub struct ScreenPatch {
    pub base_revision: u64,
    pub revision: u64,
    /// Replacement rows, indexed from zero.
    pub changed_rows: Vec<ChangedRow>,
    /// Zero-based cursor position and visibility after applying the patch.
    pub cursor: Cursor,
    pub mouse: (vt100::MouseProtocolMode, vt100::MouseProtocolEncoding),
    pub history_drop: usize,
    pub history_rows: Vec<Arc<[Option<vt100::Cell>]>>,
}

pub struct ChangedRow {
    pub index: u16,
    pub cells: Arc<[vt100::Cell]>,
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub struct Cursor {
    pub position: (u16, u16),
    pub hidden: bool,
}

#[derive(Default)]
pub(crate) struct TerminalReplies(pub Vec<u8>);

impl vt100::Callbacks for TerminalReplies {
    fn unhandled_csi(
        &mut self,
        screen: &mut vt100::Screen,
        first: Option<u8>,
        second: Option<u8>,
        params: &[&[u16]],
        action: char,
    ) {
        if (first, second, action) == (None, None, 'c')
            && (params.is_empty() || params == [&[0][..]])
        {
            // Primary Device Attributes. Advertise the basic VT100 identity.
            self.0.extend_from_slice(b"\x1b[?1;0c");
        } else if (first, second, action) == (None, None, 'n') && params == [&[6][..]] {
            // ConPTY waits for this report before displaying the shell prompt.
            let (row, col) = screen.cursor_position();
            self.0.extend_from_slice(
                format!("\x1b[{};{}R", u32::from(row) + 1, u32::from(col) + 1).as_bytes(),
            );
        }
    }
}

pub(crate) struct ScreenState {
    pub parser: vt100::Parser<TerminalReplies>,
    revision: u64,
    rows: Vec<Arc<[vt100::Cell]>>,
    cursor: Cursor,
    alternate: bool,
    dimensions: (u16, u16),
    mouse: (vt100::MouseProtocolMode, vt100::MouseProtocolEncoding),
    history: (u64, usize, usize),
}

impl ScreenState {
    pub fn new(parser: vt100::Parser<TerminalReplies>) -> Self {
        let screen = parser.screen();
        let dimensions = dimensions(screen);
        let rows = (0..dimensions.0)
            .map(|row| copy_row(screen, row, dimensions.1))
            .collect();
        Self {
            revision: 0,
            rows,
            cursor: cursor(screen),
            alternate: screen.alternate_screen(),
            dimensions,
            history: screen.primary_history_position(),
            mouse: mouse(screen),
            parser,
        }
    }

    pub fn snapshot(&self) -> ScreenSnapshot {
        ScreenSnapshot {
            revision: self.revision,
            screen: Arc::new(self.parser.screen().clone()),
        }
    }

    pub fn update(&mut self) -> Option<ScreenUpdate> {
        let screen = self.parser.screen();
        let next_dimensions = dimensions(screen);
        let next_cursor = cursor(screen);
        let next_mouse = mouse(screen);
        let mouse_changed = self.mouse != next_mouse;
        self.mouse = next_mouse;
        let alternate = screen.alternate_screen();
        let history = screen.primary_history_position();
        let (epoch, position, retained) = history;
        let (old_epoch, old_position, old_retained) = self.history;
        self.history = history;
        if self.dimensions != next_dimensions
            || self.alternate != alternate
            || old_epoch != epoch
            || position < old_position
        {
            self.dimensions = next_dimensions;
            self.alternate = alternate;
            self.cursor = next_cursor;
            self.rows = (0..next_dimensions.0)
                .map(|row| copy_row(screen, row, next_dimensions.1))
                .collect();
            self.revision += 1;
            return Some(ScreenUpdate::Snapshot(self.snapshot()));
        }

        let mut changed_rows = Vec::new();
        for (index, cached) in self.rows.iter_mut().enumerate() {
            let index = index as u16;
            if cached.iter().enumerate().any(|(col, cell)| {
                let current = screen.cell(index, col as u16).unwrap();
                current != cell
                    || current.is_wide() != cell.is_wide()
                    || current.is_wide_continuation() != cell.is_wide_continuation()
            }) {
                *cached = copy_row(screen, index, next_dimensions.1);
                changed_rows.push(ChangedRow {
                    index,
                    cells: Arc::clone(cached),
                });
            }
        }
        let added = (position - old_position).min(retained);
        let history_drop = old_retained.saturating_sub(retained - added);
        let history_rows = screen
            .buffer_rows(false)
            .skip(retained - added)
            .take(added)
            .map(|row| row.map(|cell| cell.cloned()).collect())
            .collect();
        if changed_rows.is_empty()
            && self.cursor == next_cursor
            && added == 0
            && history_drop == 0
            && !mouse_changed
        {
            return None;
        }
        let base_revision = self.revision;
        self.revision += 1;
        self.cursor = next_cursor;
        Some(ScreenUpdate::Patch(Arc::new(ScreenPatch {
            base_revision,
            revision: self.revision,
            changed_rows,
            cursor: next_cursor,
            mouse: next_mouse,
            history_drop,
            history_rows,
        })))
    }
}

fn dimensions(screen: &vt100::Screen) -> (u16, u16) {
    let (rows, cols) = screen.size();
    (rows.get(), cols.get())
}

fn cursor(screen: &vt100::Screen) -> Cursor {
    Cursor {
        position: screen.cursor_position(),
        hidden: screen.hide_cursor(),
    }
}

fn copy_row(screen: &vt100::Screen, row: u16, cols: u16) -> Arc<[vt100::Cell]> {
    (0..cols)
        .map(|col| screen.cell(row, col).unwrap().clone())
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::num::NonZeroU16;

    #[test]
    fn publishes_mouse_mode_changes_without_cell_changes() {
        let size = NonZeroU16::new(4).unwrap();
        let mut state = ScreenState::new(vt100::Parser::new_with_callbacks(
            size,
            size,
            10,
            TerminalReplies::default(),
        ));
        state.parser.process(b"\x1b[?1002h\x1b[?1006h");
        let Some(ScreenUpdate::Patch(patch)) = state.update() else {
            panic!("expected mouse mode patch");
        };
        assert!(patch.changed_rows.is_empty());
        assert_eq!(
            patch.mouse,
            (
                vt100::MouseProtocolMode::ButtonMotion,
                vt100::MouseProtocolEncoding::Sgr
            )
        );
    }

    #[test]
    fn emits_revisioned_row_and_cursor_patches_and_resets_on_buffer_switch() {
        let size = NonZeroU16::new(4).unwrap();
        let mut state = ScreenState::new(vt100::Parser::new_with_callbacks(
            size,
            size,
            10,
            TerminalReplies::default(),
        ));
        assert!(state.update().is_none());

        state.parser.process(b"\x1b[31mX");
        let Some(ScreenUpdate::Patch(patch)) = state.update() else {
            panic!("expected a row patch");
        };
        assert_eq!((patch.base_revision, patch.revision), (0, 1));
        assert_eq!(patch.changed_rows.len(), 1);
        assert_eq!(patch.changed_rows[0].index, 0);
        let cell = &patch.changed_rows[0].cells[0];
        assert_eq!(cell.contents(), "X");
        assert_eq!(cell.fgcolor(), vt100::Color::Idx(1));

        state.parser.process(b"\x1b[2;2H");
        let Some(ScreenUpdate::Patch(patch)) = state.update() else {
            panic!("expected a cursor patch");
        };
        assert_eq!((patch.base_revision, patch.revision), (1, 2));
        assert!(patch.changed_rows.is_empty());
        assert_eq!(patch.cursor.position, (1, 1));

        state.parser.process(b"\x1b[?1049h");
        let Some(ScreenUpdate::Snapshot(snapshot)) = state.update() else {
            panic!("expected a replacement snapshot");
        };
        assert_eq!(snapshot.revision, 3);
        assert!(snapshot.screen.alternate_screen());
    }
}

pub(super) fn mouse(
    screen: &vt100::Screen,
) -> (vt100::MouseProtocolMode, vt100::MouseProtocolEncoding) {
    (
        screen.mouse_protocol_mode(),
        screen.mouse_protocol_encoding(),
    )
}
