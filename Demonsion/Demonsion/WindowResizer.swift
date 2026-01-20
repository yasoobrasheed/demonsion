import Cocoa
import ApplicationServices

class WindowResizer {
    static let shared = WindowResizer()

    struct WindowInfo {
        let element: AXUIElement
        let app: NSRunningApplication
        let position: CGPoint
        let size: CGSize
    }

    func resizeAllWindows(from source: DisplayConfiguration, to target: DisplayConfiguration) {
        // Calculate ratios
        let widthRatio = target.width / source.width
        let heightRatio = target.height / source.height

        print("Resizing windows with ratio: \(widthRatio) x \(heightRatio)")

        // Get all windows
        let windows = getAllWindows()

        for windowInfo in windows {
            resizeWindow(windowInfo, widthRatio: widthRatio, heightRatio: heightRatio)
        }

        print("Resized \(windows.count) windows")
    }

    func resizeWindowsOnCurrentDisplay(from source: DisplayConfiguration, to target: DisplayConfiguration) {
        guard let currentDisplay = DisplayManager.shared.currentDisplay else {
            print("No current display found")
            return
        }

        let widthRatio = target.width / source.width
        let heightRatio = target.height / source.height

        let windows = getAllWindows()
        let displayBounds = CGDisplayBounds(currentDisplay.id)

        for windowInfo in windows {
            // Only resize windows that are on the current display
            if displayBounds.contains(windowInfo.position) {
                resizeWindow(windowInfo, widthRatio: widthRatio, heightRatio: heightRatio)
            }
        }
    }

    private func getAllWindows() -> [WindowInfo] {
        var allWindows: [WindowInfo] = []

        let runningApps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular
        }

        for app in runningApps {
            let appElement = AXUIElementCreateApplication(app.processIdentifier)
            let windows = getWindowsForApp(appElement, app: app)
            allWindows.append(contentsOf: windows)
        }

        return allWindows
    }

    private func getWindowsForApp(_ appElement: AXUIElement, app: NSRunningApplication) -> [WindowInfo] {
        var windowsRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)

        guard result == .success,
              let windows = windowsRef as? [AXUIElement] else {
            return []
        }

        return windows.compactMap { window -> WindowInfo? in
            guard let position = getWindowPosition(window),
                  let size = getWindowSize(window) else {
                return nil
            }

            return WindowInfo(
                element: window,
                app: app,
                position: position,
                size: size
            )
        }
    }

    private func getWindowPosition(_ window: AXUIElement) -> CGPoint? {
        var positionValue: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue)

        guard result == .success, let value = positionValue else {
            return nil
        }

        var point = CGPoint.zero
        AXValueGetValue(value as! AXValue, .cgPoint, &point)
        return point
    }

    private func getWindowSize(_ window: AXUIElement) -> CGSize? {
        var sizeValue: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue)

        guard result == .success, let value = sizeValue else {
            return nil
        }

        var size = CGSize.zero
        AXValueGetValue(value as! AXValue, .cgSize, &size)
        return size
    }

    private func resizeWindow(_ windowInfo: WindowInfo, widthRatio: CGFloat, heightRatio: CGFloat) {
        let window = windowInfo.element

        // Calculate new position and size
        let newX = windowInfo.position.x * widthRatio
        let newY = windowInfo.position.y * heightRatio
        let newWidth = windowInfo.size.width * widthRatio
        let newHeight = windowInfo.size.height * heightRatio

        // Set new position
        var newPosition = CGPoint(x: newX, y: newY)
        if let positionValue = AXValueCreate(.cgPoint, &newPosition) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        }

        // Set new size
        var newSize = CGSize(width: newWidth, height: newHeight)
        if let sizeValue = AXValueCreate(.cgSize, &newSize) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        }
    }

    // Check if we have accessibility permissions
    func hasAccessibilityPermissions() -> Bool {
        return AXIsProcessTrusted()
    }

    func requestAccessibilityPermissions() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}
