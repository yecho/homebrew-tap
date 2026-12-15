# OpenLogi — built from source, no pre-built binaries.
#
# Why a formula and not a cask: a downloaded DMG carries the quarantine flag
# and trips Gatekeeper. This formula compiles the app on the user's own
# machine, so the binaries are born local and there is nothing to distrust.
#
# The build uses the project's own bundler (`cargo xtask macos bundle`),
# which produces the real OpenLogi.app: production bundle identity, the agent
# and overlay nested as login-item helpers (each its own TCC responsible
# process), the embedded launchd service plist, and the CLI. A hand-rolled
# three-binary bundle cannot work: the agent must be LaunchServices-launched
# from its nested helper for its Accessibility / Input Monitoring grants to
# stick, and the GUI registers that service on first launch.
class Openlogi < Formula
  desc "Local-first alternative to Logitech Options+ for Logitech HID++ devices"
  homepage "https://github.com/yecho/OpenLogi"
  url "https://github.com/yecho/OpenLogi/archive/refs/tags/v0.8.20.tar.gz"
  sha256 "cb4541ff0a454a501bf1235ff23d555a59dcc5606846c9613cd0ded7a7019d75"
  license "MIT"

  # `cargo xtask macos bundle` shells out to `cargo bundle` (cargo-bundle) to
  # wrap the GUI binary; without it on PATH the bundler installs it itself,
  # which needs a writable cargo home. A declared dependency avoids that.
  depends_on "cargo-bundle" => :build

  # Full Xcode (with the Metal Toolchain component) is required: the GUI
  # compiles GPUI's Metal shaders, and the icon step needs Xcode 26+'s actool.
  # Command Line Tools alone are not enough.
  depends_on xcode: :build

  depends_on macos: :ventura

  # The build fetches crate dependencies from crates.io and GitHub. Newer
  # Homebrew allows this by default; the explicit declaration keeps it working
  # on versions that deny network in the build sandbox.
  allow_network_access! :build

  def install
    # Build the app bundle with the project's own bundler. It builds the four
    # release binaries, assembles OpenLogi.app (identity, nested helpers,
    # launchd plist, CLI, icons), and ad-hoc signs when no Developer ID
    # identity is present.
    system "cargo", "run", "-p", "xtask", "--", "macos", "bundle"

    app = buildpath/"target/release/bundle/osx/OpenLogi.app"
    (prefix/"Applications").install app

    # The CLI binary rides inside the app bundle; expose it on PATH too.
    bin.install_symlink prefix/"Applications/OpenLogi.app/Contents/MacOS/openlogi"
  end

  def caveats
    <<~EOS
      OpenLogi was installed to:
        #{prefix}/Applications/OpenLogi.app

      Launch it once from there (or add it to the Dock). On first launch the
      app registers its background agent as a login item and asks for the
      permissions it needs:
        - Accessibility       (remapping buttons)
        - Input Monitoring    (reading device events)

      Configuration lives in ~/.config/openlogi/config.toml.
    EOS
  end

  test do
    app = prefix/"Applications/OpenLogi.app"
    assert_predicate app, :directory?
    assert_predicate app/"Contents/MacOS/openlogi-desktop", :executable?
    assert_predicate app/"Contents/MacOS/openlogi", :executable?
    # The agent and overlay ride along as nested login-item helpers.
    agent = app/"Contents/Library/LoginItems/OpenLogi Agent.app/Contents/MacOS/openlogi-agent"
    overlay = app/"Contents/Library/LoginItems/OpenLogi Overlay.app/Contents/MacOS/openlogi-overlay"
    assert_predicate agent, :executable?
    assert_predicate overlay, :executable?
  end
end
