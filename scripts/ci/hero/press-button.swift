// Presses the first button with this title in an app's windows, like a person clicking it.
// Used to close first-launch "What's New" screens before a screenshot.
//   swiftc scripts/ci/hero/press-button.swift -o /tmp/press-button && /tmp/press-button com.apple.iCal Continue
import AppKit
import ApplicationServices

func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var value: AnyObject?
    return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value : nil
}

func find(_ element: AXUIElement, title: String, depth: Int = 0) -> AXUIElement? {
    if depth > 12 { return nil }
    if attribute(element, kAXRoleAttribute) as? String == kAXButtonRole,
       attribute(element, kAXTitleAttribute) as? String == title { return element }
    for child in (attribute(element, kAXChildrenAttribute) as? [AXUIElement]) ?? [] {
        if let hit = find(child, title: title, depth: depth + 1) { return hit }
    }
    return nil
}

let args = CommandLine.arguments
guard args.count >= 3, let app = NSRunningApplication.runningApplications(withBundleIdentifier: args[1]).first else {
    print("not running"); exit(0)
}
let element = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetMessagingTimeout(element, 3)
for window in (attribute(element, kAXWindowsAttribute) as? [AXUIElement]) ?? [] {
    if let button = find(window, title: args[2]) {
        print("pressed \(args[2]): \(AXUIElementPerformAction(button, kAXPressAction as CFString).rawValue)")
        exit(0)
    }
}
print("no \(args[2]) button")
