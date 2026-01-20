import Cocoa
import Combine

struct DisplayInfo: Identifiable, Equatable {
    let id: CGDirectDisplayID
    let width: CGFloat
    let height: CGFloat
    let scaleFactor: CGFloat
    let isMain: Bool

    var description: String {
        "\(Int(width)) × \(Int(height))"
    }
}

class DisplayManager: ObservableObject {
    static let shared = DisplayManager()

    @Published var displays: [DisplayInfo] = []
    @Published var currentDisplay: DisplayInfo?

    private var displayReconfigurationCallback: CGDisplayReconfigurationCallBack?

    init() {
        updateDisplays()
        registerForDisplayChanges()
    }

    deinit {
        unregisterFromDisplayChanges()
    }

    func updateDisplays() {
        var displayCount: UInt32 = 0
        var displayIDs: [CGDirectDisplayID] = []

        // Get the number of active displays
        CGGetActiveDisplayList(0, nil, &displayCount)

        if displayCount > 0 {
            displayIDs = [CGDirectDisplayID](repeating: 0, count: Int(displayCount))
            CGGetActiveDisplayList(displayCount, &displayIDs, &displayCount)
        }

        displays = displayIDs.compactMap { displayID -> DisplayInfo? in
            let bounds = CGDisplayBounds(displayID)
            let mode = CGDisplayCopyDisplayMode(displayID)

            let scaleFactor: CGFloat
            if let mode = mode {
                scaleFactor = CGFloat(mode.pixelWidth) / CGFloat(mode.width)
            } else {
                scaleFactor = 1.0
            }

            return DisplayInfo(
                id: displayID,
                width: bounds.width,
                height: bounds.height,
                scaleFactor: scaleFactor,
                isMain: CGDisplayIsMain(displayID) != 0
            )
        }

        // Set current display (main display or first available)
        currentDisplay = displays.first(where: { $0.isMain }) ?? displays.first
    }

    func getDisplayContaining(point: NSPoint) -> DisplayInfo? {
        for display in displays {
            let bounds = CGDisplayBounds(display.id)
            if bounds.contains(point) {
                return display
            }
        }
        return nil
    }

    func getDisplayForWindow(_ window: AXUIElement) -> DisplayInfo? {
        var positionValue: CFTypeRef?
        let positionResult = AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue)

        guard positionResult == .success,
              let positionValue = positionValue else {
            return nil
        }

        var point = CGPoint.zero
        AXValueGetValue(positionValue as! AXValue, .cgPoint, &point)

        return getDisplayContaining(point: NSPoint(x: point.x, y: point.y))
    }

    private func registerForDisplayChanges() {
        CGDisplayRegisterReconfigurationCallback({ displayID, flags, userInfo in
            DispatchQueue.main.async {
                DisplayManager.shared.updateDisplays()
            }
        }, nil)
    }

    private func unregisterFromDisplayChanges() {
        CGDisplayRemoveReconfigurationCallback({ displayID, flags, userInfo in
            // Empty callback for removal
        }, nil)
    }
}
