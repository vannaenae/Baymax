import Foundation
import AppKit
import ApplicationServices

enum SnapZone: String, CaseIterable, Identifiable {
    case leftHalf, rightHalf, topHalf, bottomHalf
    case leftThird, centerThird, rightThird
    case topLeftQuarter, topRightQuarter, bottomLeftQuarter, bottomRightQuarter
    case maximize

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .leftHalf, .rightHalf: return "rectangle.lefthalf.filled"
        case .topHalf, .bottomHalf: return "rectangle.tophalf.filled"
        case .leftThird, .centerThird, .rightThird: return "rectangle.split.3x1"
        case .topLeftQuarter, .topRightQuarter, .bottomLeftQuarter, .bottomRightQuarter: return "rectangle.split.2x2"
        case .maximize: return "arrow.up.left.and.arrow.down.right"
        }
    }

    func frame(in screenFrame: CGRect) -> CGRect {
        let w = screenFrame.width
        let h = screenFrame.height
        switch self {
        case .leftHalf: return CGRect(x: screenFrame.minX, y: screenFrame.minY, width: w / 2, height: h)
        case .rightHalf: return CGRect(x: screenFrame.midX, y: screenFrame.minY, width: w / 2, height: h)
        case .topHalf: return CGRect(x: screenFrame.minX, y: screenFrame.minY, width: w, height: h / 2)
        case .bottomHalf: return CGRect(x: screenFrame.minX, y: screenFrame.midY, width: w, height: h / 2)
        case .leftThird: return CGRect(x: screenFrame.minX, y: screenFrame.minY, width: w / 3, height: h)
        case .centerThird: return CGRect(x: screenFrame.minX + w / 3, y: screenFrame.minY, width: w / 3, height: h)
        case .rightThird: return CGRect(x: screenFrame.minX + 2 * w / 3, y: screenFrame.minY, width: w / 3, height: h)
        case .topLeftQuarter: return CGRect(x: screenFrame.minX, y: screenFrame.minY, width: w / 2, height: h / 2)
        case .topRightQuarter: return CGRect(x: screenFrame.midX, y: screenFrame.minY, width: w / 2, height: h / 2)
        case .bottomLeftQuarter: return CGRect(x: screenFrame.minX, y: screenFrame.midY, width: w / 2, height: h / 2)
        case .bottomRightQuarter: return CGRect(x: screenFrame.midX, y: screenFrame.midY, width: w / 2, height: h / 2)
        case .maximize: return screenFrame
        }
    }
}

/// Moves/resizes the frontmost window using the public Accessibility API
/// (AXUIElement) — the same mechanism apps like Rectangle and Magnet use.
/// Requires the user to grant MacNotch Accessibility permission once
/// (System Settings → Privacy & Security → Accessibility). This is a
/// picker-triggered snap (choose a zone from the expanded notch or a
/// hotkey), not live drag-to-edge detection — that would need a global
/// mouse-drag monitor and a preview overlay, noted as a roadmap item.
enum WindowSnapManager {
    static var hasAccessibilityPermission: Bool {
        AXIsProcessTrusted()
    }

    static func requestAccessibilityPermission() {
        let options: [String: Bool] = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static func snapFrontmostWindow(to zone: SnapZone) {
        guard hasAccessibilityPermission else {
            requestAccessibilityPermission()
            return
        }
        guard let screen = NSScreen.main, let window = frontmostWindow() else { return }

        var targetFrame = zone.frame(in: screen.visibleFrame)
        // AXUIElement positions are top-left-origin; NSScreen frames are
        // bottom-left-origin, so flip the Y axis before applying.
        targetFrame.origin.y = screen.frame.maxY - targetFrame.maxY

        var position = targetFrame.origin
        var size = targetFrame.size

        if let positionValue = AXValueCreate(.cgPoint, &position) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        }
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        }
    }

    private static func frontmostWindow() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)

        var windowRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &windowRef)
        guard result == .success, let windowRef, CFGetTypeID(windowRef) == AXUIElementGetTypeID() else { return nil }
        return (windowRef as! AXUIElement)
    }
}
