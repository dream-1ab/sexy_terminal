This directory contains the alacritty_terminal 0.26.0 crate source from crates.io.
The daemon uses three local extensions:

- Read either screen grid without switching buffers.
- Track scrollback appends and clears even when the retained row count stays fixed.
- Retain X10 mouse press-only reporting for the existing wire protocol.

Upstream test fixtures are omitted. The daemon exercises the integration in its
terminal screen and attachment tests.
