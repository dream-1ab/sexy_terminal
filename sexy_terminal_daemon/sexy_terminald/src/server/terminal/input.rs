#[derive(Debug)]
pub enum TerminalCommand {
    Key {
        key: Key,
        modifiers: Modifiers,
    },
    Text(String),
    /// Client-encoded input for terminal replies and additional input protocols.
    ProtocolBytes(Vec<u8>),
}

#[derive(Debug)]
pub enum Key {
    Char(char),
    Arrow(Direction),
    Enter,
    Backspace,
    Tab,
    Escape,
}

#[derive(Debug)]
pub enum Direction {
    Up,
    Down,
    Right,
    Left,
}

#[derive(Debug, Default)]
pub struct Modifiers {
    pub shift: bool,
    pub alt: bool,
    pub ctrl: bool,
}

impl TerminalCommand {
    pub(crate) fn into_bytes(self, application_cursor: bool) -> Vec<u8> {
        match self {
            Self::Text(text) => text.into_bytes(),
            Self::ProtocolBytes(bytes) => bytes,
            Self::Key { key, modifiers } => key.encode(modifiers, application_cursor),
        }
    }
}

impl Key {
    fn encode(self, modifiers: Modifiers, application_cursor: bool) -> Vec<u8> {
        if let Self::Arrow(direction) = self {
            let final_char = match direction {
                Direction::Up => 'A',
                Direction::Down => 'B',
                Direction::Right => 'C',
                Direction::Left => 'D',
            };
            let parameter = 1
                + u8::from(modifiers.shift)
                + 2 * u8::from(modifiers.alt)
                + 4 * u8::from(modifiers.ctrl);
            return if parameter > 1 {
                format!("\x1b[1;{parameter}{final_char}").into_bytes()
            } else {
                let prefix = if application_cursor { b'O' } else { b'[' };
                vec![0x1b, prefix, final_char as u8]
            };
        }

        let mut bytes = Vec::new();
        if modifiers.alt {
            bytes.push(0x1b);
        }
        match self {
            Self::Char(ch) => {
                // The client supplies the character produced by its keyboard layout.
                let control = if modifiers.ctrl {
                    match ch.to_ascii_uppercase() {
                        c @ ('@'..='_' | ' ') => Some(c as u8 & 0x1f),
                        '4' => Some(0x1c),
                        '5' => Some(0x1d),
                        '6' => Some(0x1e),
                        '7' => Some(0x1f),
                        '?' => Some(0x7f),
                        _ => None,
                    }
                } else {
                    None
                };
                if let Some(control) = control {
                    bytes.push(control);
                } else {
                    bytes.extend_from_slice(ch.encode_utf8(&mut [0; 4]).as_bytes());
                }
            }
            Self::Enter => bytes.push(b'\r'),
            Self::Backspace => bytes.push(0x7f),
            Self::Tab if modifiers.shift => bytes.extend_from_slice(b"\x1b[Z"),
            Self::Tab => bytes.push(b'\t'),
            Self::Escape => bytes.push(0x1b),
            Self::Arrow(_) => unreachable!(),
        }
        bytes
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn encodes_control_characters_and_mode_dependent_arrows() {
        let ctrl = || Modifiers {
            ctrl: true,
            ..Modifiers::default()
        };
        assert_eq!(Key::Char('c').encode(ctrl(), false), b"\x03");
        assert_eq!(
            Key::Arrow(Direction::Right).encode(Modifiers::default(), false),
            b"\x1b[C"
        );
        assert_eq!(
            Key::Arrow(Direction::Right).encode(Modifiers::default(), true),
            b"\x1bOC"
        );
        assert_eq!(
            Key::Arrow(Direction::Right).encode(ctrl(), true),
            b"\x1b[1;5C"
        );
    }
}
