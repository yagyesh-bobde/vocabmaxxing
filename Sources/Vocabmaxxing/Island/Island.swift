import AppKit
import VocabmaxxingCore

/// A black shape that grows out of the notch, shows a word, then shrinks back.
/// On a screen without a notch it grows out of the top edge instead.
final class Island {
    private var panel: NSPanel?
    private var view: IslandView?
    private var timer: Timer?

    func show(_ word: Word, topic: String, for seconds: Double) {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
        else { return }
        timer?.invalidate()

        // Already open on this screen: morph from its current shape to the new word.
        let old = panel?.screen == screen ? view : nil
        let next = IslandView(word: word, topic: topic, screen: screen)
        next.onHover = { [weak self] inside in
            self?.timer?.invalidate()
            if !inside { self?.closeLater(1.5) }
        }
        next.onClick = { [weak self] in self?.close() }

        let frame = NSRect(x: screen.frame.midX - next.frame.width / 2, y: screen.frame.maxY - next.frame.height,
                           width: next.frame.width, height: next.frame.height)
        let window = IslandPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.animationBehavior = .none // we animate the shape ourselves
        window.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        window.contentView = next
        window.setFrame(frame, display: true)
        next.open(from: old?.currentShape)
        window.orderFrontRegardless()
        panel?.orderOut(nil)
        panel = window
        view = next
        closeLater(seconds)
    }

    private func closeLater(_ seconds: Double) {
        let next = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in self?.close() }
        next.tolerance = 0.2
        timer = next
    }

    private func close() {
        timer?.invalidate()
        guard let closing = view else { return }
        closing.close { [weak self] in
            // A new word may have replaced this view while it was closing.
            guard let self, self.view === closing else { return }
            self.panel?.orderOut(nil)
            self.panel = nil
            self.view = nil
        }
    }
}

private final class IslandPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    // Let the window cover the menu bar instead of being pushed below it.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}
