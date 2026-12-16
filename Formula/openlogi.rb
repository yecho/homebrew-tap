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
  url "https://github.com/yecho/OpenLogi/archive/dc9a49000522880f995231309bc8ea46af9a10ea.tar.gz"
  sha256 "d740805ac28bbc56c9ea8711680c2d837483ec9b425333c39cb1cd678150f5ab"
  license "MIT"
  version "0.9.1-dev"

  depends_on "cargo-bundle" => :build
  depends_on "rust" => :build
  depends_on macos: :ventura

  # The build fetches crate dependencies from crates.io and GitHub. Newer
  # Homebrew allows this by default; the explicit declaration keeps it working
  # on versions that deny network in the build sandbox.
  allow_network_access! :build

  def install
    # Disable competing Logitech software that would conflict with OpenLogi's
    # HID++ device access. Both Logi Options+ and G HUB run background daemons
    # that grab the same devices OpenLogi needs.
    disable_competing_logitech_software

    # The four release binaries the bundle carries: the GUI, the CLI, and the
    # agent and overlay that ride along as nested login-item helpers.
    system "cargo", "build", "--locked", "--release",
           "--package", "openlogi-desktop", "--bin", "openlogi-desktop",
           "--package", "openlogi", "--bin", "openlogi",
           "--package", "openlogi-agent", "--bin", "openlogi-agent",
           "--package", "openlogi-overlay", "--bin", "openlogi-overlay"

    # The .app skeleton: Info.plist from the desktop crate's manifest plus the
    # GUI binary. Identical to what `cargo xtask macos bundle` runs here.
    # cargo bundle has no --manifest-path, so we run it from the crate dir.
    with_env("CARGO_BUNDLE_SKIP_BUILD" => "1") do
      Dir.chdir("crates/openlogi-desktop") do
        system "cargo", "bundle", "--release", "--format", "osx"
      end
    end

    app = buildpath/"target/release/bundle/osx/OpenLogi.app"
    contents = app/"Contents"
    plist = contents/"Info.plist"

    # Production identity and the Launch Services keys cargo-bundle cannot
    # carry for this manifest, stamped exactly as the project's bundler stamps
    # them (openlogi_core::brand + info_plist). cargo-bundle already writes the
    # identity keys from the manifest, so these Set the values it would;
    # LSMinimumSystemVersion and the URL type are absent and get Added.
    system "/usr/libexec/PlistBuddy", "-c", "Set :CFBundleIdentifier org.openlogi.openlogi", plist
    system "/usr/libexec/PlistBuddy", "-c", "Set :CFBundleName OpenLogi", plist
    system "/usr/libexec/PlistBuddy", "-c", "Set :CFBundleDisplayName OpenLogi", plist
    cam_desc = "OpenLogi previews your Logitech webcam locally. Video never leaves your Mac."
    system "/usr/libexec/PlistBuddy", "-c", "Add :NSCameraUsageDescription string #{cam_desc}", plist
    system "/usr/libexec/PlistBuddy", "-c", "Add :LSMinimumSystemVersion string 13.0", plist

    # The openlogi:// URL type cargo-bundle writes only from a metadata table
    # this manifest does not carry.
    system "/usr/libexec/PlistBuddy", "-c", "Add :CFBundleURLTypes array", plist
    system "/usr/libexec/PlistBuddy", "-c", "Add :CFBundleURLTypes:0 dict", plist
    system "/usr/libexec/PlistBuddy", "-c", "Add :CFBundleURLTypes:0:CFBundleURLName string OpenLogi", plist
    system "/usr/libexec/PlistBuddy", "-c", "Add :CFBundleURLTypes:0:CFBundleTypeRole string Viewer", plist
    system "/usr/libexec/PlistBuddy", "-c", "Add :CFBundleURLTypes:0:CFBundleURLSchemes array", plist
    system "/usr/libexec/PlistBuddy", "-c", "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string openlogi", plist

    # The CLI rides inside the bundle beside the GUI.
    cp buildpath/"target/release/openlogi", contents/"MacOS/openlogi"

    # Bundle the device asset registry so the GUI has images for all known
    # devices without needing a network fetch on first launch.
    system buildpath/"target/release/openlogi", "assets", "sync",
           "--out", contents/"Resources/assets"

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
    (launch_agents/"org.openlogi.agent.service.plist").write <<~XML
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

  # Disable Logi Options+ and G HUB services/processes that would conflict
  # with OpenLogi's HID++ device access. Both run background daemons that
  # grab the same devices. Best-effort: if the software isn't installed,
  # the unload commands fail silently.
  def disable_competing_logitech_software
    # Unload launchd services (ignore failures if not present).
    %w[
      /Library/LaunchDaemons/com.logitech.GHUB.agent.plist
      /Library/LaunchAgents/com.logitech.GHUB.plist
      /Library/LaunchDaemons/com.logitech.logioptions.plist
      /Library/LaunchAgents/com.logitech.logioptions.plist
      /Library/LaunchAgents/com.logitech.ghub.plist
      /Library/LaunchDaemons/com.logitech.ghub.plist
    ].each do |plist|
      next unless File.exist?(plist)
      system "/bin/launchctl", "unload", "-w", plist
    end
  end

  def embed_helper(contents, name, executable, bundle_id)
    helper = contents/"Library/LoginItems/OpenLogi #{name}.app"
    mkdir_p helper/"Contents/MacOS"
    cp "#{buildpath}/target/release/#{executable}",
       helper/"Contents/MacOS/#{executable}"
    (helper/"Contents/Info.plist").write <<~XML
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

  def post_install
    # Install the agent's LaunchAgent plist with absolute paths and bootstrap it.
    # The GUI will register via SMAppService on first launch (which uses the
    # bundle-relative BundleProgram), but we need the agent running now.
    app_path = prefix/"Applications/OpenLogi.app"
    agent_binary = app_path/"Contents/Library/LoginItems/OpenLogi Agent.app/Contents/MacOS/openlogi-agent"
    
    return unless agent_binary.exist?
    
    launch_agents = Dir.home/"Library/LaunchAgents"
    mkdir_p launch_agents
    
    (launch_agents/"org.openlogi.agent.service.plist").write <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTD/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>Label</key>
        <string>org.openlogi.agent.service</string>
        <key>ProgramArguments</key>
        <array>
          <string>#{agent_binary}</string>
        </array>
        <key>RunAtLoad</key>
        <true/>
        <key>KeepAlive</key>
        <dict>
          <key>SuccessfulExit</key>
          <false/>
        </dict>
      </dict>
      </plist>
    XML
    
    uid = Etc.getuid
    
    # Bootout any stale registration.
    system "/bin/launchctl", "bootout", "gui/#{uid}/org.openlogi.agent.service" rescue nil
    
    # Bootstrap the service.
    system "/bin/launchctl", "bootstrap", "gui/#{uid}", (launch_agents/"org.openlogi.agent.service.plist").to_s rescue nil
    
    # Kickstart it so it starts immediately.
    system "/bin/launchctl", "kickstart", "gui/#{uid}/org.openlogi.agent.service" rescue nil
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
