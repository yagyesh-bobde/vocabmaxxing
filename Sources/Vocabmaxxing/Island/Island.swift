import AppKit
import VocabmaxxingCore

/// A black shape that grows out of the notch, shows a word, then shrinks back.
/// On a screen without a notch it grows out of the top edge instead.
final class Island {
    private var panel: IslandPanel?
    private var view: IslandView?
    private var timer: Timer?
    private var onClosed: (() -> Void)?
    /// The user is typing in it.
    private(set) var isInUse = false

    private var screen: NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    }

    func show(_ word: Word, topic: String, picture: Extras.Picture?, seen: SeenButton, for seconds: Double) {
        guard !isInUse, let screen else { return }
        let next = IslandView(word: word, topic: topic, picture: picture, seen: seen, screen: screen)
        next.onHover = { [weak self] inside in
            self?.timer?.invalidate()
            if !inside { self?.closeLater(1.5) }
        }
        next.onClick = { [weak self] in self?.close() }
        present(next, on: screen)
        closeLater(seconds)
    }

    /// Opens something to type in. The app in front stays in front, and gets the keyboard back afterwards.
    func open(_ content: IslandContent, onClosed: (() -> Void)? = nil) {
        if isInUse { close() }
        guard let screen else { onClosed?(); return }
        content.onDone = { [weak self, weak content] in
            if let content, content.window === self?.panel { self?.close() }
        }
        self.onClosed = onClosed
        isInUse = true
        let window = present(IslandView(content, room: SearchView.tallest + 100, screen: screen), on: screen)
        window.takesKeys = true
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(content.firstKeyView)
        window.onLostKeys = { [weak self, weak content] in
            if (content as? ShortcutView)?.keepsOpenAfterLosingKeys() != true { self?.close() }
        }
    }

    @discardableResult
    private func present(_ next: IslandView, on screen: NSScreen) -> IslandPanel {
        timer?.invalidate()
        // Already open on this screen: morph from its current shape to the new one.
        let old = panel?.screen == screen ? view : nil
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
        return window
    }

    private func closeLater(_ seconds: Double) {
        let next = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in self?.close() }
        next.tolerance = 0.2
        timer = next
    }

    func close() {
        timer?.invalidate()
        guard let closing = view else { return }
        if isInUse, let panel {
            isInUse = false
            // Give the keyboard back now, not after the animation.
            panel.onLostKeys = nil
            panel.takesKeys = false
            if panel.isKeyWindow {
                panel.orderOut(nil)
                panel.orderFrontRegardless()
            }
            onClosed?()
            onClosed = nil
        }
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
    var takesKeys = false
    var onLostKeys: (() -> Void)?

    override var canBecomeKey: Bool { takesKeys }
    override func resignKey() {
        super.resignKey()
        onLostKeys?()
    }
    /// ⌘W
    override func performClose(_ sender: Any?) { onLostKeys?() }
    // Let the window cover the menu bar instead of being pushed below it.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}
