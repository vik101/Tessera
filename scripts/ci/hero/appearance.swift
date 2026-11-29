// Switches macOS to light or dark mode, the way the switch in System Settings does, with no prompt.
//   swift scripts/ci/hero/appearance.swift dark|light
import Foundation

let dark = CommandLine.arguments.count > 1 && CommandLine.arguments[1] == "dark"
typealias SetTheme = @convention(c) (Bool) -> Void
if let skyLight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW),
   let symbol = dlsym(skyLight, "SLSSetAppearanceThemeLegacy") {
    unsafeBitCast(symbol, to: SetTheme.self)(dark)
    print("set \(dark ? "dark" : "light") with SkyLight")
} else {
    print("SkyLight's switch isn't there")
}
DistributedNotificationCenter.default().postNotificationName(
    .init("AppleInterfaceThemeChangedNotification"), object: nil, userInfo: nil, deliverImmediately: true)
