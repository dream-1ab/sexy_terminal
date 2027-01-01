mod buffer;

use alacritty_terminal::{grid::Dimensions, index::Line, term::cell::Cell};
use buffer::ScreenBuffer;
use std::{num::NonZeroU16, sync::Arc};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MouseMode {
    None,
    Press,
    PressRelease,
    ButtonMotion,
    AnyMotion,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MouseEncoding {
    Default,
    Utf8,
    Sgr,
}

#[derive(Clone)]
pub struct ScreenSnapshot {
    pub revision: u64,
    pub screen: Arc<buffer::Screen>,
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
    pub mouse: (MouseMode, MouseEncoding),
    pub history_drop: usize,
    pub history_rows: Vec<Arc<[Cell]>>,
}

pub struct ChangedRow {
    pub index: u16,
    pub cells: Arc<[Cell]>,
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub struct Cursor {
    pub position: (u16, u16),
    pub hidden: bool,
}

pub(crate) struct ScreenState {
    buffer: ScreenBuffer,
    revision: u64,
    rows: Vec<Arc<[Cell]>>,
    cursor: Cursor,
    alternate: bool,
    dimensions: (u16, u16),
    mouse: (MouseMode, MouseEncoding),
    history: (u64, usize, usize),
}

impl ScreenState {
    pub fn new(rows: NonZeroU16, cols: NonZeroU16, scrollback: usize) -> Self {
        let buffer = ScreenBuffer::new(rows, cols, scrollback);
        let grid = buffer.active();
        let dimensions = (rows.get(), cols.get());
        let rows = (0..dimensions.0)
            .map(|row| Arc::from(&grid[Line(row.into())][..]))
            .collect();
        Self {
            revision: 0,
            rows,
            cursor: buffer.cursor(),
            alternate: buffer.alternate(),
            dimensions,
            history: (0, 0, 0),
            mouse: buffer.mouse(),
            buffer,
        }
    }

    pub fn process(&mut self, bytes: &[u8]) -> Vec<u8> {
        self.buffer.process(bytes)
    }

    pub fn resize(&mut self, rows: NonZeroU16, cols: NonZeroU16) {
        self.buffer.resize(rows, cols);
    }

    pub fn application_cursor(&self) -> bool {
        self.buffer.application_cursor()
    }

    pub fn snapshot(&self) -> ScreenSnapshot {
        ScreenSnapshot {
            revision: self.revision,
            screen: Arc::new(self.buffer.snapshot()),
        }
    }

    pub fn update(&mut self) -> Option<ScreenUpdate> {
        let grid = self.buffer.active();
        let next_dimensions = (grid.screen_lines() as u16, grid.columns() as u16);
        let next_cursor = self.buffer.cursor();
        let next_mouse = self.buffer.mouse();
        let mouse_changed = self.mouse != next_mouse;
        self.mouse = next_mouse;
        let alternate = self.buffer.alternate();
        let primary = self.buffer.primary();
        let (epoch, position) = primary.history_position();
        let history = (epoch, position, primary.history_size());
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
                .map(|row| Arc::from(&grid[Line(row.into())][..]))
                .collect();
            self.revision += 1;
            return Some(ScreenUpdate::Snapshot(self.snapshot()));
        }

        let mut changed_rows = Vec::new();
        for (index, cached) in self.rows.iter_mut().enumerate() {
            let index = index as u16;
            let current = &grid[Line(index.into())][..];
            if cached.as_ref() != current {
                *cached = Arc::from(current);
                changed_rows.push(ChangedRow {
                    index,
                    cells: Arc::clone(cached),
                });
            }
        }
        let added = (position - old_position).min(retained);
        let history_drop = old_retained.saturating_sub(retained - added);
        let history_rows = (-(added as i32)..0)
            .map(|row| Arc::from(&primary[Line(row)][..]))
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

#[cfg(test)]
mod tests {
    use super::*;
    use std::num::NonZeroU16;

    #[test]
    fn publishes_mouse_mode_changes_without_cell_changes() {
        let size = NonZeroU16::new(4).unwrap();
        let mut state = ScreenState::new(size, size, 10);
        state.process(b"\x1b[?1002h\x1b[?1006h");
        let Some(ScreenUpdate::Patch(patch)) = state.update() else {
            panic!("expected mouse mode patch");
        };
        assert!(patch.changed_rows.is_empty());
        assert_eq!(patch.mouse, (MouseMode::ButtonMotion, MouseEncoding::Sgr));
    }

    #[test]
    fn emits_revisioned_row_and_cursor_patches_and_resets_on_buffer_switch() {
        let size = NonZeroU16::new(4).unwrap();
        let mut state = ScreenState::new(size, size, 10);
        assert!(state.update().is_none());

        state.process(b"\x1b[31mX");
        let Some(ScreenUpdate::Patch(patch)) = state.update() else {
            panic!("expected a row patch");
        };
        assert_eq!((patch.base_revision, patch.revision), (0, 1));
        assert_eq!(patch.changed_rows.len(), 1);
        assert_eq!(patch.changed_rows[0].index, 0);
        let cell = &patch.changed_rows[0].cells[0];
        assert_eq!(cell.c, 'X');
        assert_eq!(
            cell.fg,
            alacritty_terminal::vte::ansi::Color::Named(
                alacritty_terminal::vte::ansi::NamedColor::Red
            )
        );

        state.process(b"\x1b[2;2H");
        let Some(ScreenUpdate::Patch(patch)) = state.update() else {
            panic!("expected a cursor patch");
        };
        assert_eq!((patch.base_revision, patch.revision), (1, 2));
        assert!(patch.changed_rows.is_empty());
        assert_eq!(patch.cursor.position, (1, 1));

        state.process(b"\x1b[?1049h");
        let Some(ScreenUpdate::Snapshot(snapshot)) = state.update() else {
            panic!("expected a replacement snapshot");
        };
        assert_eq!(snapshot.revision, 3);
        assert!(snapshot.screen.alternate_screen());
    }

    #[test]
    fn reflow_replaces_primary_history_even_during_alternate_screen() {
        let rows = NonZeroU16::new(5).unwrap();
        let wide = NonZeroU16::new(12).unwrap();
        let narrow = NonZeroU16::new(8).unwrap();
        let mut state = ScreenState::new(rows, wide, 10);
        state.process(
            "history-abc界efgh\r\n2\r\n3\r\n4\r\n5\r\n6\r\n7\x1b[?1049h\x1b[Habcdefghijkl"
                .as_bytes(),
        );
        state.update();
        state.resize(rows, narrow);
        let Some(ScreenUpdate::Snapshot(snapshot)) = state.update() else {
            panic!("resize must send a fresh snapshot");
        };
        let line = |row: &[Cell]| {
            row.iter()
                .map(|cell| cell.c)
                .collect::<String>()
                .trim_end()
                .to_owned()
        };
        let primary: Vec<_> = snapshot.screen.buffer_rows(false).map(line).collect();
        assert_eq!(&primary[..3], &["history-", "abc界 efg", "h"]);
        assert_eq!(
            line(snapshot.screen.active_rows().next().unwrap()),
            "abcdefgh"
        );
        assert!(snapshot.screen.alternate_screen());

        state.resize(rows, wide);
        let Some(ScreenUpdate::Snapshot(snapshot)) = state.update() else {
            panic!("growing must replace history again");
        };
        let primary: Vec<_> = snapshot.screen.buffer_rows(false).map(line).collect();
        assert_eq!(&primary[..2], &["history-abc", "界 efgh"]);
    }

    #[test]
    fn history_patches_drop_evicted_rows_and_reset_on_clear() {
        let size = NonZeroU16::new(2).unwrap();
        let mut state = ScreenState::new(size, size, 2);
        state.process(b"1\r\n2\r\n3\r\n4");
        let Some(ScreenUpdate::Patch(first)) = state.update() else {
            panic!("expected first history patch");
        };
        assert_eq!(first.history_rows.len(), 2);
        state.process(b"\r\n5");
        let Some(ScreenUpdate::Patch(next)) = state.update() else {
            panic!("expected history patch at capacity");
        };
        assert_eq!(next.history_drop, 1);
        assert_eq!(next.history_rows[0][0].c, '3');
        state.process(b"\x1b[3J\r\n6\r\n7");
        let Some(ScreenUpdate::Snapshot(snapshot)) = state.update() else {
            panic!("clearing and refilling history must replace cached rows");
        };
        assert_eq!(snapshot.screen.primary_history_len(), 2);
    }
}
