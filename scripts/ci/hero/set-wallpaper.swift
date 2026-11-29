// Sets the desktop picture on every screen. No permission prompt, unlike System Events.
//   swift scripts/ci/hero/set-wallpaper.swift /tmp/wallpaper.png
import AppKit

let url = URL(fileURLWithPath: CommandLine.arguments[1])
for screen in NSScreen.screens {
    do {
        try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [.imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue, .allowClipping: true])
        print("set on \(screen.localizedName)")
    } catch {
        print("failed on \(screen.localizedName): \(error)")
    }
}
