import AppKit
import SwiftUI

/// Covers every display during a break. Esc closes it.
final class BreakScreen {
    private var panels: [NSPanel] = []

    func show(model: AppModel) {
        hide()
        panels = NSScreen.screens.map { screen in
            let panel = BreakPanel(
                contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .screenSaver
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.onCancel = { [weak self] in self?.hide() }
            panel.contentView = NSHostingView(rootView: BreakScreenView(close: { [weak self] in self?.hide() }).environment(model))
            panel.setFrame(screen.frame, display: true)
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            panel.animator().alphaValue = 1
            return panel
        }
        panels.first?.makeKey()
    }

    func hide() {
        panels.forEach { $0.orderOut(nil) }
        panels = []
    }
}

private final class BreakPanel: NSPanel {
    var onCancel: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { onCancel?() }
}
