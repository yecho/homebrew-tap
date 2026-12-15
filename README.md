# yecho's Homebrew Tap

Personal Homebrew tap for OpenLogi and other projects.

## Installation

```bash
# Add the tap
brew tap yecho/tap

# Install OpenLogi (builds from source)
brew install yecho/tap/openlogi
```

**Note**: This formula builds OpenLogi from source using Rust/Cargo. The build may take several minutes on first install.

## Available Packages

### Formulas

- **openlogi** — Lightweight, local-first alternative to Logitech Options+ for Logitech HID++ devices (builds from source)

## Updating

```bash
# Update the tap
brew update

# Upgrade OpenLogi (will rebuild)
brew upgrade yecho/tap/openlogi
```

## Uninstalling

```bash
# Remove OpenLogi
brew uninstall openlogi

# Remove the tap (optional)
brew untap yecho/tap
```

## What Gets Installed

- **OpenLogi.app** — GUI application at `#{prefix}/OpenLogi.app`
- **openlogi-agent** — Background agent for device detection
- **openlogi-overlay** — On-screen overlay for actions

## After Installation

1. Start the agent: `openlogi-agent`
2. Launch the GUI: `open /opt/homebrew/OpenLogi.app`
3. Grant permissions when macOS asks (Accessibility, Input Monitoring)

## About

This is a personal Homebrew tap maintained by [@yecho](https://github.com/yecho).

The formula builds OpenLogi from source to avoid macOS Gatekeeper/security prompts that can occur with pre-built binaries.

For OpenLogi documentation, visit the [main repository](https://github.com/AprilNEA/OpenLogi).