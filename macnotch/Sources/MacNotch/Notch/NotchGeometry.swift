import AppKit

/// Describes the physical notch (if any) on a given screen, plus a sensible
/// fallback for Macs that don't have one (external displays, older laptops,
/// the non-notch MacBook Air/Pro models).
struct NotchGeometry {
    let hasNotch: Bool
    let notchWidth: CGFloat
    let notchHeight: CGFloat

    static func forScreen(_ screen: NSScreen) -> NotchGeometry {
        let frame = screen.frame
        let topInset = screen.safeAreaInsets.top

        guard topInset > 0 else {
            // No hardware notch — fall back to a small pill that sits just
            // under the menu bar instead of pretending a notch exists.
            return NotchGeometry(hasNotch: false, notchWidth: 190, notchHeight: 30)
        }

        var width: CGFloat = 200
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            let computed = frame.width - left.width - right.width
            if computed > 0 {
                width = computed
            }
        }

        return NotchGeometry(hasNotch: true, notchWidth: width, notchHeight: topInset)
    }
}
