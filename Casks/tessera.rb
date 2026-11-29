# Homebrew cask for Tessera. Install with:
#   brew tap vik101/tessera https://github.com/vik101/Tessera
#   brew install --cask vik101/tessera/tessera
# Tessera updates itself, so the cask always fetches the newest release.
cask "tessera" do
  version :latest
  sha256 :no_check

  url "https://github.com/vik101/Tessera/releases/latest/download/Tessera.zip"
  name "Tessera"
  desc "Rectangle-style snapping, adaptive auto-tiling and a tiling tree, with a CLI"
  homepage "https://github.com/vik101/Tessera"

  auto_updates true
  depends_on macos: :sequoia

  app "Tessera.app"
  binary "#{appdir}/Tessera.app/Contents/Resources/bin/tessera"

  # Tessera isn't notarized by Apple, so macOS would refuse to open a download.
  # Homebrew installs it, so Homebrew clears the "downloaded from the internet" mark.
  postflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/Tessera.app"]
  end

  uninstall quit: "com.vikram.Tessera"

  zap trash: [
    "~/Library/Application Support/com.vikram.Tessera",
    "~/Library/Preferences/com.vikram.Tessera.plist",
  ]
end
