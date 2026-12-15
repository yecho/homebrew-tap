class Openlogi < Formula
  desc "Lightweight, local-first alternative to Logitech Options+ for Logitech HID++ devices"
  homepage "https://github.com/AprilNEA/OpenLogi"
  url "https://github.com/AprilNEA/OpenLogi/archive/refs/tags/v0.8.20.tar.gz"
  sha256 "REPLACE_WITH_ACTUAL_SHA256"
  license "MIT"
  
  head "https://github.com/AprilNEA/OpenLogi.git", branch: "master"

  depends_on :macos
  depends_on rust: :build

  def install
    # Build the GUI app
    system "cargo", "build", "--release", "-p", "openlogi-desktop"
    system "cargo", "build", "--release", "-p", "openlogi-agent"
    system "cargo", "build", "--release", "-p", "openlogi-overlay"
    
    # Create app bundle structure
    app_dir = buildpath/"OpenLogi.app"
    contents_dir = app_dir/"Contents"
    macos_dir = contents_dir/"MacOS"
    
    # Create directories
    macos_dir.mkpath
    
    # Copy binaries
    cp buildpath/"target/release/openlogi-desktop", macos_dir/"OpenLogi"
    cp buildpath/"target/release/openlogi-agent", macos_dir/"openlogi-agent"
    cp buildpath/"target/release/openlogi-overlay", macos_dir/"openlogi-overlay"
    
    # Create Info.plist
    (contents_dir/"Info.plist").write <<~EOS
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>CFBundleExecutable</key>
        <string>OpenLogi</string>
        <key>CFBundleIdentifier</key>
        <string>org.openlogi.openlogi</string>
        <key>CFBundleName</key>
        <string>OpenLogi</string>
        <key>CFBundlePackageType</key>
        <string>APPL</string>
        <key>CFBundleShortVersionString</key>
        <string>#{version}</string>
        <key>CFBundleVersion</key>
        <string>#{version}</string>
        <key>LSMinimumSystemVersion</key>
        <string>13.0</string>
        <key>NSHighResolutionCapable</key>
        <true/>
      </dict>
      </plist>
    EOS
    
    # Install app to Homebrew prefix
    (prefix/"OpenLogi.app").install app_dir
    
    # Install CLI binaries
    bin.install "target/release/openlogi-agent" => "openlogi-agent"
    bin.install "target/release/openlogi-overlay" => "openlogi-overlay"
  end

  def post_install
    # Create necessary directories
    (var/"openlogi").mkpath
    (var/"log").mkpath
  end

  def caveats
    <<~EOS
      OpenLogi has been installed to:
        #{prefix}/OpenLogi.app
      
      To start the agent (required for device detection):
        openlogi-agent
      
      Or launch the GUI app:
        open #{prefix}/OpenLogi.app
      
      Configuration is stored in:
        #{var}/openlogi/config.toml
    EOS
  end

  test do
    # Test that binaries exist and are executable
    assert_predicate bin/"openlogi-agent", :executable?
    assert_predicate bin/"openlogi-overlay", :executable?
    
    # Test that app bundle exists
    assert_predicate prefix/"OpenLogi.app", :directory?
    assert_predicate prefix/"OpenLogi.app/Contents/MacOS/OpenLogi", :executable?
  end
end