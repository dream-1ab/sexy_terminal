<p align="center">
  <img src="frontend/desktop/assets/app_icon_reference.png" alt="Sexy Terminal logo" width="180">
</p>

<h1 align="center">Sexy Terminal</h1>

<p align="center">A Flutter desktop terminal workspace for organizing repeatable project workflows.</p>

Sexy Terminal is a native Flutter terminal for local and remote work. Open projects in separate windows, arrange terminals into docked tabs and splits, and return to running sessions after disconnecting.

## Features

- **Native desktop rendering.** Flutter uses Impeller for GPU-accelerated rendering, without Electron or webviews.
- **Local and SSH workspaces.** Group named sessions by project, keep layouts on your device, and configure SSH port forwarding.
- **Persistent sessions.** The daemon keeps sessions running when a workspace window closes or a client disconnects.
- **Automatic startup commands.** Start shells or programs, then send a sequence of commands to set up repeatable workflows such as model training and monitoring.
- **1,000+ color themes.** Choose a global theme or set a palette for an individual session.
- **Resource monitor and file browser.** View live CPU, RAM, GPU, and VRAM readings where available. Browse, manage, and transfer files on the connected host.
- **Multilingual input and file drops.** Use system input methods for text such as Chinese and Uyghur, and drop files into a terminal to insert their paths.
- **Privacy.** Zero telemetry and no account required. Workspace profiles are stored on the machine running the daemon.
- **Use your own tools.** Run coding agents and other CLI tools in the terminal with your choice of provider.

## Screenshots

![Docked terminal workspace with multilingual input](screenshots/multilingual-terminal.png)

![Workspace with terminal, resource monitor, and file browser](screenshots/workspace-tools.png)

![Remote workspace with GPU and VRAM monitoring, file browser, and workspace manager](screenshots/remote-gpu-workspace.png)

![Workspace manager showing local and SSH connections](screenshots/workspace-manager.png)

<p align="center">
  <img src="screenshots/ssh-port-forwarding.png" alt="SSH port forwarding settings" width="48%">
  <img src="screenshots/connection-details.png" alt="Connection diagnostics and hardware inventory" width="48%">
</p>

## Usage

Run `python3 build_all.py` on the Apple Silicon build Mac to create a local release. The command requires Python 3.11+, the FVM Flutter SDK, Rust with the daemon and Android targets, Zig and `cargo-zigbuild`, Xcode, and the Android SDK and NDK. It uses OrbStack Ubuntu for Linux daemon checks and a Windows x64 Flutter SDK and Visual Studio in the Parallels guest. The Windows guest needs to be reachable over SSH and have the repository mounted as a shared folder. Run `python3 build_all.py --help` to override the machine names and SDK paths.

The daemon version in `sexy_terminal_daemon/sexy_terminald/Cargo.toml` also sets the app version for macOS, Windows, and Android. Run `python3 frontend/desktop/tool/build_daemon.py` before building Flutter directly. It stages the daemon binaries, generates their manifest, and synchronizes both Flutter pubspecs. The shared build number is `major * 10000 + minor * 100 + patch`.

The command runs tests and stages the daemon executables, macOS and Windows archives, Android APK, and SHA-256 checksums under `prebuild_binaries/releases/<daemon-version>/`. Rebuilding the same version places the new artifacts in a timestamped subfolder so the previous build remains available. Artifacts are staged only after verification. Release distribution is manual. The Android APK uses the current debug signing configuration, and the script does not notarize the macOS app.

See [USAGE.md](USAGE.md) for workspace profiles, terminal sessions, and startup command examples.

## Why this project exists

AI is useful, but it is not needed everywhere. Many terminal applications use Electron or webviews to render a command-line interface, and some require an account. Sexy Terminal is built for people who want a focused native terminal without those dependencies, while still having multi-window workspaces, randomized docking layouts, and automatic startup commands.

## Questions and answers

### Will Sexy Terminal integrate AI agents or AI models?

Not at this time, and there are no plans to add built-in coding agents. If you need an AI coding agent, use a dedicated tool such as `codex-cli`, OpenCode, or Pi alongside Sexy Terminal.

### Why Flutter?

The first implementation used PySide6 and Python. The retained-model GUI approach made the terminal interface more complex to build, and it did not offer a clear performance or resource-usage advantage over current Flutter. Flutter provides a strong native desktop foundation with GPU-accelerated rendering through Impeller, so Sexy Terminal was rebuilt with Flutter.

<p align="center">Made with Flutter and ❤️</p>

## License

See [LICENSE](LICENSE) for details.
