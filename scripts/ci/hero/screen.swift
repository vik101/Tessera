// Gives the main screen its sharpest roomy mode: a Retina (2x) mode at least 1440 points wide if there is
// one, else the biggest mode up to 2560x1600. Prints every mode so a run can show what the Mac offered.
//   swift scripts/ci/hero/screen.swift
import CoreGraphics

let display = CGMainDisplayID()
let options = [kCGDisplayShowDuplicateLowResolutionModes: kCFBooleanTrue] as CFDictionary
let modes = ((CGDisplayCopyAllDisplayModes(display, options) as? [CGDisplayMode]) ?? []).filter { $0.isUsableForDesktopGUI() }
for mode in modes { print("mode \(mode.width)x\(mode.height) points, \(mode.pixelWidth)x\(mode.pixelHeight) pixels") }

let retina = modes.filter { $0.pixelWidth == 2 * $0.width && $0.width >= 1440 && $0.width <= 1920 }
let plain = modes.filter { $0.width <= 2560 && $0.height <= 1600 }
let area = { (m: CGDisplayMode) in m.width * m.height }
if let best = retina.max(by: { area($0) < area($1) }) ?? plain.max(by: { area($0) < area($1) }) {
    var config: CGDisplayConfigRef?
    CGBeginDisplayConfiguration(&config)
    CGConfigureDisplayWithDisplayMode(config, display, best, nil)
    let result = CGCompleteDisplayConfiguration(config, .forSession)
    print("chose \(best.width)x\(best.height) points, \(best.pixelWidth)x\(best.pixelHeight) pixels: \(result.rawValue)")
}
print("now \(CGDisplayBounds(display).size)")
