import AppKit
import SwiftUI
import Combine

/// Drives the expand/collapse state of one notch window. Hover expands
/// after a short configurable delay (so a passing cursor doesn't trigger
/// it); the pill collapses again shortly after the cursor leaves, or
/// immediately on click-to-toggle.
final class NotchViewModel: ObservableObject {
    @Published var isExpanded = false
    /// Which module the expanded view is currently showing. Falls back to
    /// the active profile's default (or first enabled) module when nil.
    @Published var focusedModule: ModuleKind?

    let geometry: NotchGeometry
    let environment: AppEnvironment

    let collapsedSize: CGSize
    let expandedSize = CGSize(width: 460, height: 300)

    private var pendingWork: DispatchWorkItem?

    init(geometry: NotchGeometry, environment: AppEnvironment) {
        self.geometry = geometry
        self.environment = environment
        self.collapsedSize = CGSize(
            width: max(geometry.notchWidth, 140),
            height: max(geometry.notchHeight, 30)
        )
    }

    func handleHover(_ hovering: Bool) {
        pendingWork?.cancel()
        guard environment.preferences.expandOnHover else { return }

        let delay = hovering ? environment.preferences.hoverDelay : 0.4
        let targetState = hovering

        let work = DispatchWorkItem { [weak self] in
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                self?.isExpanded = targetState
            }
        }
        pendingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    func toggleByClick() {
        pendingWork?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            isExpanded.toggle()
        }
    }

    var currentContentSize: CGSize { isExpanded ? expandedSize : collapsedSize }

    /// The rectangle (in the fixed-size panel's local coordinates, AppKit
    /// bottom-left origin) that should actually intercept mouse events.
    /// Everything outside it passes through to whatever is beneath —
    /// menu bar items, the desktop, other windows.
    func interactiveFrame(in panelSize: CGSize) -> CGRect {
        let size = currentContentSize
        let x = (panelSize.width - size.width) / 2
        let y = panelSize.height - size.height
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }
}
