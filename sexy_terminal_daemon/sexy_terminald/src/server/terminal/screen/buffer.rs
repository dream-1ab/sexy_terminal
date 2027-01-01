use std::{
    num::NonZeroU16,
    sync::{Arc, Mutex},
    time::Duration,
};

use alacritty_terminal::{
    Grid, Term,
    event::{Event, EventListener},
    grid::Dimensions,
    index::Line,
    term::{Config, TermMode, cell::Cell},
    vte::ansi::{Processor, Timeout},
};

use super::{Cursor, MouseEncoding, MouseMode};

struct Size(NonZeroU16, NonZeroU16);

impl Dimensions for Size {
    fn total_lines(&self) -> usize {
        self.screen_lines()
    }
    fn screen_lines(&self) -> usize {
        self.0.get().into()
    }
    fn columns(&self) -> usize {
        self.1.get().into()
    }
}

#[derive(Clone, Default)]
struct Replies(Arc<Mutex<Vec<u8>>>);

impl EventListener for Replies {
    fn send_event(&self, event: Event) {
        if let Event::PtyWrite(response) = event {
            // Keep the device identity advertised by the previous buffer.
            let bytes = if response == "\x1b[?6c" {
                b"\x1b[?1;0c"
            } else {
                response.as_bytes()
            };
            self.0.lock().unwrap().extend_from_slice(bytes);
        }
    }
}

// The PTY reader publishes each input batch and has no synchronized-update timer.
#[derive(Default)]
struct ImmediateUpdates;

impl Timeout for ImmediateUpdates {
    fn set_timeout(&mut self, _: Duration) {}
    fn clear_timeout(&mut self) {}
    fn pending_timeout(&self) -> bool {
        false
    }
}

pub(super) struct ScreenBuffer {
    term: Term<Replies>,
    processor: Processor<ImmediateUpdates>,
    replies: Replies,
}

impl ScreenBuffer {
    pub(super) fn new(rows: NonZeroU16, cols: NonZeroU16, scrollback: usize) -> Self {
        let replies = Replies::default();
        let config = Config {
            scrolling_history: scrollback,
            ..Config::default()
        };
        let term = Term::new(config, &Size(rows, cols), replies.clone());
        Self {
            term,
            processor: Processor::new(),
            replies,
        }
    }

    pub(super) fn process(&mut self, bytes: &[u8]) -> Vec<u8> {
        self.processor.advance(&mut self.term, bytes);
        std::mem::take(&mut *self.replies.0.lock().unwrap())
    }

    pub(super) fn resize(&mut self, rows: NonZeroU16, cols: NonZeroU16) {
        self.term.resize(Size(rows, cols));
    }

    pub(super) fn application_cursor(&self) -> bool {
        self.term.mode().contains(TermMode::APP_CURSOR)
    }

    pub(super) fn alternate(&self) -> bool {
        self.term.mode().contains(TermMode::ALT_SCREEN)
    }

    pub(super) fn active(&self) -> &Grid<Cell> {
        self.term.grid()
    }

    pub(super) fn primary(&self) -> &Grid<Cell> {
        self.term.screen_grid(false)
    }

    pub(super) fn cursor(&self) -> Cursor {
        grid_cursor(
            self.active(),
            !self.term.mode().contains(TermMode::SHOW_CURSOR),
        )
    }

    pub(super) fn mouse(&self) -> (MouseMode, MouseEncoding) {
        let mode = self.term.mode();
        let tracking = if mode.contains(TermMode::MOUSE_MOTION) {
            MouseMode::AnyMotion
        } else if mode.contains(TermMode::MOUSE_DRAG) {
            MouseMode::ButtonMotion
        } else if mode.contains(TermMode::MOUSE_REPORT_CLICK) {
            MouseMode::PressRelease
        } else if mode.contains(TermMode::MOUSE_X10) {
            MouseMode::Press
        } else {
            MouseMode::None
        };
        let encoding = if mode.contains(TermMode::SGR_MOUSE) {
            MouseEncoding::Sgr
        } else if mode.contains(TermMode::UTF8_MOUSE) {
            MouseEncoding::Utf8
        } else {
            MouseEncoding::Default
        };
        (tracking, encoding)
    }

    pub(super) fn snapshot(&self) -> Screen {
        Screen {
            primary: self.primary().clone(),
            alternate: self.term.screen_grid(true).clone(),
            alternate_active: self.alternate(),
            cursor_hidden: self.cursor().hidden,
            mouse: self.mouse(),
        }
    }
}

pub struct Screen {
    primary: Grid<Cell>,
    alternate: Grid<Cell>,
    alternate_active: bool,
    cursor_hidden: bool,
    mouse: (MouseMode, MouseEncoding),
}

impl Screen {
    fn grid(&self, alternate: bool) -> &Grid<Cell> {
        if alternate {
            &self.alternate
        } else {
            &self.primary
        }
    }

    pub fn size(&self) -> (NonZeroU16, NonZeroU16) {
        let grid = self.grid(self.alternate_active);
        (
            NonZeroU16::new(grid.screen_lines() as u16).unwrap(),
            NonZeroU16::new(grid.columns() as u16).unwrap(),
        )
    }

    pub fn alternate_screen(&self) -> bool {
        self.alternate_active
    }
    pub fn primary_history_len(&self) -> usize {
        self.primary.history_size()
    }
    pub fn mouse(&self) -> (MouseMode, MouseEncoding) {
        self.mouse
    }

    pub fn active_rows(&self) -> impl Iterator<Item = &[Cell]> {
        let grid = self.grid(self.alternate_active);
        (0..grid.screen_lines() as i32).map(move |row| &grid[Line(row)][..])
    }

    pub fn buffer_rows(&self, alternate: bool) -> impl Iterator<Item = &[Cell]> {
        let grid = self.grid(alternate);
        (-(grid.history_size() as i32)..grid.screen_lines() as i32)
            .map(move |row| &grid[Line(row)][..])
    }

    pub fn scrollback_len(&self) -> usize {
        self.grid(self.alternate_active).history_size()
    }

    pub fn scrollback(&self, offset: usize, count: usize) -> impl Iterator<Item = &[Cell]> {
        let grid = self.grid(self.alternate_active);
        let end = -(offset as i32);
        (end - count as i32..end).map(move |row| &grid[Line(row)][..])
    }

    pub fn cursor(&self, alternate: bool) -> Cursor {
        grid_cursor(
            self.grid(alternate),
            self.cursor_hidden && alternate == self.alternate_active,
        )
    }

    #[cfg(test)]
    pub fn contents(&self) -> String {
        self.active_rows()
            .map(|row| {
                row.iter()
                    .map(|cell| cell.c)
                    .collect::<String>()
                    .trim_end()
                    .to_owned()
            })
            .collect::<Vec<_>>()
            .join("\n")
    }
}

fn grid_cursor(grid: &Grid<Cell>, hidden: bool) -> Cursor {
    let position = grid.cursor.point;
    Cursor {
        position: (position.line.0 as u16, position.column.0 as u16),
        hidden,
    }
}
