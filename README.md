# yecho's Homebrew Tap

Personal Homebrew tap for OpenLogi and other projects.

## Installation

```bash
brew tap yecho/tap
brew install yecho/tap/openlogi
```

**This formula builds OpenLogi from source** with Rust/Cargo. There are no
pre-built binaries to download, so nothing trips macOS Gatekeeper — the
binaries are compiled on your own machine. The first build takes several
minutes.

### Prerequisites

- **Full Xcode** (with the Metal Toolchain component), not just the Command
  Line Tools. The GUI compiles GPUI's Metal shaders, and the icon step needs
  Xcode 26+'s `actool`.
- A Rust toolchain (Homebrew installs `rust` automatically as a build
  dependency if you don't have one).

## What gets installed

- `OpenLogi.app` at `#{prefix}/Applications/OpenLogi.app` — the GUI, with the
  background agent and the Actions Ring overlay nested inside as login-item
  helpers, and the `openlogi` CLI in `Contents/MacOS`.
- `openlogi` symlinked into `#{prefix}/bin`.

## After installation

Launch the app once. On first launch it registers its background agent as a
login item and asks for the permissions it needs:

- **Accessibility** — remapping buttons
- **Input Monitoring** — reading device events

Configuration lives in `~/.config/openlogi/config.toml`.

## Updating

```bash
brew update
brew upgrade yecho/tap/openlogi   # rebuilds from source
```

## Uninstalling

```bash
brew uninstall openlogi
brew untap yecho/tap              # optional
```

## About

This is a personal Homebrew tap maintained by [@yecho](https://github.com/yecho).

The formula builds from the [yecho/OpenLogi](https://github.com/yecho/OpenLogi)
fork, which carries additional features (spotlight/gesture support and more)
on top of upstream. For upstream documentation, see the
[main repository](https://github.com/AprilNEA/OpenLogi).