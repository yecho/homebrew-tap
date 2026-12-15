cask "openlogi" do
  arch arm: "arm64", intel: "x86_64"

  version "0.8.20"
  sha256 arm:   "REPLACE_WITH_ACTUAL_SHA256_ARM64",
         intel: "REPLACE_WITH_ACTUAL_SHA256_X64"

  url "https://github.com/AprilNEA/OpenLogi/releases/download/v#{version}/OpenLogi-v#{version}-macos-#{arch}.dmg"
  name "OpenLogi"
  desc "Lightweight, local-first alternative to Logitech Options+ for Logitech HID++ devices"
  homepage "https://github.com/AprilNEA/OpenLogi"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: :ventura

  app "OpenLogi.app"

  zap trash: [
    "~/.config/openlogi",
    "~/.local/share/openlogi",
    "~/Library/Caches/org.openlogi.openlogi",
    "~/Library/Preferences/org.openlogi.openlogi.plist",
    "~/Library/Saved Application State/org.openlogi.openlogi.savedState",
  ]
end