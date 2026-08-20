import AppKit
import SwiftUI
import Combine

/// A borderless, non-activating panel that never becomes key — it should
/// never steal focus or keystrokes from whatever app the user is actually
/// working in.
final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// The panel's content view is always sized to fit the *expanded* notch, so
/// resizing/repositioning the window never has to happen mid-animation.
/// Instead, this view only accepts mouse events inside `interactiveRect` —
/// everywhere else (i.e. most of the menu bar strip) passes clicks straight
/// through to whatever's underneath, so Control Center, the clock, etc.
/// stay fully clickable.
final class InteractiveRegionHostingView<Content: View>: NSHostingView<Content> {
    var interactiveRect: CGRect = .zero

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard interactiveRect.contains(point) else { return nil }
        return super.hitTest(point)
    }
}

final class NotchWindowController: NSWindowController {
    private let viewModel: NotchViewModel
    private weak var hostingView: InteractiveRegionHostingView<NotchContainerView>?
    private var cancellables = Set<AnyCancellable>()

    init(screen: NSScreen, environment: AppEnvironment) {
        let geometry = NotchGeometry.forScreen(screen)
        let viewModel = NotchViewModel(geometry: geometry, environment: environment)
        self.viewModel = viewModel

        let panelSize = CGSize(
            width: viewModel.expandedSize.width + 40,
            height: viewModel.expandedSize.height + 40
        )
        let frame = CGRect(
            x: screen.frame.midX - panelSize.width / 2,
            y: screen.frame.maxY - panelSize.height,
            width: panelSize.width,
            height: panelSize.height
        )

        let panel = NotchPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isMovable = false

        super.init(window: panel)

        let hosting = InteractiveRegionHostingView(rootView: NotchContainerView(viewModel: viewModel))
        hosting.frame = NSRect(origin: .zero, size: panelSize)
        hosting.interactiveRect = viewModel.interactiveFrame(in: panelSize)
        panel.contentView = hosting
        hostingView = hosting

        panel.orderFrontRegardless()

        viewModel.$isExpanded
            .sink { [weak self] _ in
                guard let self else { return }
                self.hostingView?.interactiveRect = self.viewModel.interactiveFrame(in: panelSize)
            }
            .store(in: &cancellables)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func screenParametersChanged() {
        guard let screen = window?.screen ?? NSScreen.main else { return }
        let panelSize = window?.frame.size ?? .zero
        let frame = CGRect(
            x: screen.frame.midX - panelSize.width / 2,
            y: screen.frame.maxY - panelSize.height,
            width: panelSize.width,
            height: panelSize.height
        )
        window?.setFrame(frame, display: true)
    }
}
