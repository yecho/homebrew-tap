# OpenLogi — built from source, no pre-built binaries.
#
# Why a formula and not a cask: a downloaded DMG carries the quarantine flag
# and trips Gatekeeper. This formula compiles the app on the user's own
# machine, so the binaries are born local and there is nothing to distrust.
#
# The build assembles the real OpenLogi.app the same way the project's own
# bundler does — production bundle identity, the agent and overlay nested as
# login-item helpers (each its own TCC responsible process), the embedded
# launchd service plist, and the CLI — minus the app icon, which is the only
# step that needs full Xcode. A hand-rolled three-binary bundle cannot work:
# the agent must be LaunchServices-launched from its nested helper for its
# Accessibility / Input Monitoring grants to stick, and the GUI registers that
# service on first launch.
class Openlogi < Formula
  desc "Local-first alternative to Logitech Options+ for Logitech HID++ devices"
  homepage "https://github.com/yecho/OpenLogi"
  url "https://github.com/yecho/OpenLogi/archive/refs/tags/v0.8.20.tar.gz"
  sha256 "cb4541ff0a454a501bf1235ff23d555a59dcc5606846c9613cd0ded7a7019d75"
  license "MIT"

  # The Rust toolchain that compiles the app. Declared so Homebrew puts
  # cargo/rustc on the build PATH; the workspace's MSRV (1.99, edition 2024)
  # is satisfied by current stable.
  depends_on "rust" => :build

  # `cargo bundle` (cargo-bundle) wraps the GUI binary in the .app skeleton.
  depends_on "cargo-bundle" => :build

  depends_on macos: :ventura

  # The build fetches crate dependencies from crates.io and GitHub. Newer
  # Homebrew allows this by default; the explicit declaration keeps it working
  # on versions that deny network in the build sandbox.
  allow_network_access! :build

  def install
    # The four release binaries the bundle carries: the GUI, the CLI, and the
    # agent and overlay that ride along as nested login-item helpers.
    system "cargo", "build", "--locked", "--release",
           "--package", "openlogi-desktop", "--bin", "openlogi-desktop",
           "--package", "openlogi", "--bin", "openlogi",
           "--package", "openlogi-agent", "--bin", "openlogi-agent",
           "--package", "openlogi-overlay", "--bin", "openlogi-overlay"

    # The .app skeleton: Info.plist from the desktop crate's manifest plus the
    # GUI binary. Identical to what `cargo xtask macos bundle` runs here.
    with_env("CARGO_BUNDLE_SKIP_BUILD" => "1") do
      system "cargo", "bundle", "--release", "--format", "osx",
             "--manifest-path", "crates/openlogi-desktop/Cargo.toml"
    end

    app = buildpath/"target/release/bundle/osx/OpenLogi.app"
    contents = app/"Contents"
    plist = contents/"Info.plist"

    # Production identity and the Launch Services keys cargo-bundle cannot
    # carry for this manifest, stamped exactly as the project's bundler stamps
    # them (openlogi_core::brand + info_plist). cargo-bundle already writes the
    # identity keys from the manifest, so these Set the values it would;
    # LSMinimumSystemVersion and the URL type are absent and get Added.
    plist_set plist, "CFBundleIdentifier", "org.openlogi.openlogi"
    plist_set plist, "CFBundleName", "OpenLogi"
    plist_set plist, "CFBundleDisplayName", "OpenLogi"
    plist_set plist, "NSCameraUsageDescription",
               "OpenLogi previews your Logitech webcam locally. Video never leaves your Mac."
    plist_add plist, "LSMinimumSystemVersion", "13.0"
    plist_add_url_type plist

    # The CLI rides inside the bundle beside the GUI.
    cp buildpath/"target/release/openlogi", contents/"MacOS/openlogi"

    # The agent and overlay as nested login-item helpers. Each is its own TCC
    # responsible process, launched by the GUI through LaunchServices.
    embed_helper contents, "Agent", "openlogi-agent", "org.openlogi.agent"
    embed_helper contents, "Overlay", "openlogi-overlay", "org.openlogi.overlay"

    # The agent's launchd service plist, embedded for SMAppService to register.
    # BundleProgram (not Program) so launchd resolves the helper relative to
    # wherever the app bundle lives; KeepAlive respawns a crashed agent while
    # a clean quit (exit 0) stays down.
    launch_agents = contents/"Library/LaunchAgents"
    mkdir_p launch_agents
    write launch_agents/"org.openlogi.agent.service.plist", <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTD/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>Label</key>
        <string>org.openlogi.agent.service</string>
        <key>BundleProgram</key>
        <string>Contents/Library/LoginItems/OpenLogi Agent.app/Contents/MacOS/openlogi-agent</string>
        <key>KeepAlive</key>
        <dict>
          <key>SuccessfulExit</key>
          <false/>
        </dict>
      </dict>
      </plist>
    XML

    # Ad-hoc sign: nested helpers first, then the app that seals them. An
    # unsigned bundle is re-signed ad-hoc on every build, so its own grants go
    # stale each time — acceptable for a source build, and the alternative
    # (no signature at all) will not launch on Apple Silicon.
    system "/usr/bin/codesign", "--force", "--sign", "-", "--timestamp=none",
           contents/"Library/LoginItems/OpenLogi Agent.app"
    system "/usr/bin/codesign", "--force", "--sign", "-", "--timestamp=none",
           contents/"Library/LoginItems/OpenLogi Overlay.app"
    system "/usr/bin/codesign", "--force", "--sign", "-", "--timestamp=none", app

    (prefix/"Applications").install app

    # The CLI binary rides inside the app bundle; expose it on PATH too.
    bin.install_symlink prefix/"Applications/OpenLogi.app/Contents/MacOS/openlogi"
  end

  # Set a string key in a plist that already exists.
  def plist_set(plist, key, value)
    system "/usr/libexec/PlistBuddy", "-c", "Set :#{key} #{value}", plist
  end

  # Add a string key that cargo-bundle did not write.
  def plist_add(plist, key, value)
    system "/usr/libexec/PlistBuddy", "-c", "Add :#{key} string #{value}", plist
  end

  # The openlogi:// URL type cargo-bundle writes only from a metadata table
  # this manifest does not carry.
  def plist_add_url_type(plist)
    system "/usr/libexec/PlistBuddy", "-c", <<~CMD, plist
      Add :CFBundleURLTypes array
      Add :CFBundleURLTypes:0 dict
      Add :CFBundleURLTypes:0:CFBundleURLName string OpenLogi
      Add :CFBundleURLTypes:0:CFBundleTypeRole string Viewer
      Add :CFBundleURLTypes:0:CFBundleURLSchemes array
      Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string openlogi
    CMD
  end

  def embed_helper(contents, name, executable, bundle_id)
    helper = contents/"Library/LoginItems/OpenLogi #{name}.app"
    mkdir_p helper/"Contents/MacOS"
    cp "#{buildpath}/target/release/#{executable}",
       helper/"Contents/MacOS/#{executable}"
    write helper/"Contents/Info.plist", <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTD/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>CFBundleName</key>
        <string>OpenLogi #{name}</string>
        <key>CFBundleDisplayName</key>
        <string>OpenLogi #{name}</string>
        <key>CFBundleExecutable</key>
        <string>#{executable}</string>
        <key>CFBundleIdentifier</key>
        <string>#{bundle_id}</string>
        <key>CFBundlePackageType</key>
        <string>APPL</string>
        <key>CFBundleShortVersionString</key>
        <string>#{version}</string>
        <key>CFBundleVersion</key>
        <string>#{version}</string>
        <key>LSMinimumSystemVersion</key>
        <string>13.0</string>
        <key>LSUIElement</key>
        <true/>
        <key>NSHighResolutionCapable</key>
        <true/>
      </dict>
      </plist>
    XML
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