import AppKit
import ApplicationServices

let bundleIdentifier = "com.apple.ScreenContinuity"

func toggleMirroring() {
    guard AXIsProcessTrusted() else {
        fail("Grant Raycast Accessibility access in System Settings.")
    }

    // Hide a focused session without closing it.
    let workspace = NSWorkspace.shared
    if let app = workspace.frontmostApplication, app.bundleIdentifier == bundleIdentifier,
       let window = mirroringWindow(app), window.attribute(kAXMinimizedAttribute) as? Bool == false {
        let application = AXUIElementCreateApplication(app.processIdentifier)
        guard AXUIElementSetAttributeValue(application, kAXHiddenAttribute as CFString, kCFBooleanTrue) == .success
        else { fail("Could not hide iPhone Mirroring.") }
        return
    }

    // Open or bring back the window before moving it.
    guard let display = builtInDisplay() else { fail("The built-in display is unavailable.") }
    guard let url = workspace.urlForApplication(withBundleIdentifier: bundleIdentifier),
          workspace.open(url) else { fail("Could not open iPhone Mirroring.") }

    let deadline = Date().addingTimeInterval(5)
    repeat {
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).first,
           app.isFinishedLaunching, !app.isHidden, let window = mirroringWindow(app) {
            if window.attribute(kAXMinimizedAttribute) as? Bool == true {
                AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            } else if let size = window.windowSize {
                placeWindow(window, size: size, display: display, app: app)
                return
            }
        }
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
    } while Date() < deadline
    fail("Could not find the iPhone Mirroring window.")
}

func builtInDisplay() -> CGRect? {
    for screen in NSScreen.screens {
        if let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
           CGDisplayIsBuiltin(id) != 0 {
            return CGDisplayBounds(id)
        }
    }
    return nil
}

func mirroringWindow(_ app: NSRunningApplication) -> AXUIElement? {
    let application = AXUIElementCreateApplication(app.processIdentifier)
    let windows = application.attribute(kAXWindowsAttribute) as? [AXUIElement]
    return windows?.first { $0.attribute(kAXSubroleAttribute) as? String == kAXStandardWindowSubrole }
}

func placeWindow(_ window: AXUIElement, size: CGSize, display: CGRect, app: NSRunningApplication) {
    // Move onto the built-in display before applying the phone layout.
    if !display.contains(window.windowFrame(size: size)) {
        var origin = CGPoint(x: display.midX - size.width / 2, y: display.midY - size.height / 2)
        guard let position = AXValueCreate(.cgPoint, &origin),
              AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, position) == .success
        else { fail("Could not move iPhone Mirroring to the built-in display.") }
    }

    // Find the native layout and positioning commands.
    let application = AXUIElementCreateApplication(app.processIdentifier)
    guard let menuBar = application.attribute(kAXMenuBarAttribute),
          CFGetTypeID(menuBar) == AXUIElementGetTypeID(),
          let view = (menuBar as! AXUIElement).item("View")?.children.first,
          let windowMenu = (menuBar as! AXUIElement).item("Window")?.children.first
    else { fail("Could not find the iPhone Mirroring menus.") }

    // Restore the current app's phone layout before centering the window.
    view.waitForLayout()
    if view.isEnabled("iPhone Size") {
        view.press("iPhone Size")
        view.waitForLayout(restoringPhoneLayout: true)
    }

    windowMenu.press("Center")
}

extension AXUIElement {
    func waitForLayout(restoringPhoneLayout: Bool = false) {
        let deadline = Date().addingTimeInterval(3)
        repeat {
            let layoutReady = !restoringPhoneLayout || !isEnabled("iPhone Size")
            if layoutReady && (isEnabled("Zoom In") || isEnabled("Zoom Out")) { return }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline
        fail("Timed out waiting for the iPhone Mirroring layout.")
    }

    func isEnabled(_ title: String) -> Bool {
        item(title)?.attribute(kAXEnabledAttribute) as? Bool == true
    }

    func press(_ title: String) {
        guard let item = item(title), item.attribute(kAXEnabledAttribute) as? Bool == true,
              AXUIElementPerformAction(item, kAXPressAction as CFString) == .success
        else { fail("Could not run \(title) in iPhone Mirroring.") }
    }

    func attribute(_ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, name as CFString, &value) == .success else { return nil }
        return value
    }

    var children: [AXUIElement] {
        attribute(kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    func item(_ title: String) -> AXUIElement? {
        children.first { $0.attribute(kAXTitleAttribute) as? String == title }
    }

    func windowFrame(size: CGSize) -> CGRect {
        var origin = CGPoint.zero
        guard let value = attribute(kAXPositionAttribute), CFGetTypeID(value) == AXValueGetTypeID(),
              AXValueGetValue(value as! AXValue, .cgPoint, &origin) else { return .null }
        return CGRect(origin: origin, size: size)
    }

    var windowSize: CGSize? {
        guard let value = attribute(kAXSizeAttribute), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var size = CGSize.zero
        guard AXValueGetValue(value as! AXValue, .cgSize, &size) else { return nil }
        return size
    }
}

func fail(_ message: String) -> Never {
    fputs("\(message)\n", stderr)
    exit(1)
}

toggleMirroring()
