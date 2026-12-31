import AppKit
import ApplicationServices

let pointerEnabled = CommandLine.arguments.contains("--pointer")
let promptsEnabled = CommandLine.arguments.contains("--prompts")
let system = AXUIElementCreateSystemWide()

func log(_ message: String) {
    print("[\(Date())] \(message)")
    fflush(stdout)
}

func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
}

func isSafe(_ point: CGPoint) -> Bool {
    var target: AXUIElement?
    guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &target) == .success,
          var element = target else { return false }
    // A label can be a child of a button or a link. Check all the way up to the window.
    for _ in 0..<24 {
        var actions: CFArray?
        guard let role = attribute(element, kAXRoleAttribute) as? String,
              AXUIElementCopyActionNames(element, &actions) == .success,
              let names = actions as? [String], PointerSafety.passive(role: role, actions: names) else { return false }
        if role == kAXWindowRole { return true }
        guard let parent = attribute(element, kAXParentAttribute), CFGetTypeID(parent) == AXUIElementGetTypeID() else { return false }
        element = parent as! AXUIElement
    }
    return false
}

func movePointer() {
    guard let origin = CGEvent(source: nil)?.location else { return }
    let candidate = {
        CGPoint(x: origin.x + Double.random(in: -24...24), y: origin.y + Double.random(in: -24...24))
    }
    guard let point = PointerSafety.destination(candidate: candidate, isSafe: isSafe),
          isSafe(point), CGEvent(source: nil)?.location == origin,
          !CGEventSource.buttonState(.hidSystemState, button: .left),
          !CGEventSource.buttonState(.hidSystemState, button: .right),
          !CGEventSource.buttonState(.hidSystemState, button: .center) else {
        log("Skipped pointer move")
        return
    }
    // Warp only: no button events, even if a window changes after the hit test.
    if CGWarpMouseCursorPosition(point) == .success { log("Moved pointer") }
}

func keepButton(in element: AXUIElement, depth: Int = 0) -> AXUIElement? {
    guard depth < 10 else { return nil }
    if attribute(element, kAXRoleAttribute) as? String == kAXButtonRole,
       let title = attribute(element, kAXTitleAttribute) as? String,
       title.lowercased() == "keep idle time" { return element }
    let children = attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
    for child in children.prefix(120) {
        if let button = keepButton(in: child, depth: depth + 1) { return button }
    }
    return nil
}

func handleIdlePrompt() -> Bool {
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: "com.netsoft.Hubstaff") {
        let element = AXUIElementCreateApplication(app.processIdentifier)
        guard let windows = attribute(element, kAXWindowsAttribute) as? [AXUIElement] else { continue }
        for window in windows {
            guard let button = keepButton(in: window) else { continue }
            let result = AXUIElementPerformAction(button, kAXPressAction as CFString)
            log("Hubstaff Keep Idle Time: \(result.rawValue)")
            return true
        }
    }
    return false
}

let parent = getppid()
guard parent > 1, pointerEnabled || promptsEnabled else { exit(1) }
if !AXIsProcessTrusted() {
    let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
    guard AXIsProcessTrustedWithOptions(options) else {
        log("Accessibility permission required")
        exit(2)
    }
}

log("Started; pointer movement: \(pointerEnabled); idle prompts: \(promptsEnabled)")
var lastMove = Date()
var lastResponse = Date.distantPast
while getppid() == parent {
    autoreleasepool {
        let keyboard = min(CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown),
                           CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .flagsChanged))
        let pointer = min(CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .mouseMoved),
                          CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .leftMouseDown))
        guard KeyboardActivity.isRecent(keyboard: keyboard, pointer: pointer) else { return }
        let now = Date()
        if promptsEnabled, now.timeIntervalSince(lastResponse) > 4, handleIdlePrompt() {
            lastResponse = now
        } else if pointerEnabled, KeyboardActivity.shouldMove(keyboard: keyboard, pointer: pointer,
                                                              sinceMove: now.timeIntervalSince(lastMove)) {
            lastMove = now
            movePointer()
        }
    }
    Thread.sleep(forTimeInterval: 2)
}
