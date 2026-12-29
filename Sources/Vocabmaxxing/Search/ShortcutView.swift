import AppKit
import VocabmaxxingCore

/// Asks for new keys in the island.
final class ShortcutView: NSView, IslandContent {
    var onResize: (() -> Void)?
    var onDone: (() -> Void)?
    /// Returns false when macOS refuses the shortcut.
    var onPick: ((Shortcut) -> Bool)?

    private static let width: CGFloat = 336
    private let title = ShortcutView.line(Design.Font.title, Design.Color.text)
    private let message = ShortcutView.line(Design.Font.small, Design.Color.textSecondary)
    private var caps: [NSView] = []
    private var held: Shortcut.Modifiers = []
    private var saved = false

    init(now shortcut: Shortcut) {
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: 100))
        title.frame = NSRect(x: 8, y: 0, width: Self.width - 16, height: 20)
        message.frame = NSRect(x: 8, y: 80, width: Self.width - 16, height: 17)
        title.stringValue = "Press the new shortcut"
        message.stringValue = "Now it is \(shortcut.parts.joined(separator: " ")). Press esc to keep it."
        addSubview(title)
        addSubview(message)
        show([])
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    var firstKeyView: NSView { self }

    // MARK: Keys

    override func flagsChanged(with event: NSEvent) {
        guard !saved else { return }
        held = Shortcut.Modifiers(event.modifierFlags)
        if !held.isEmpty { show(held.symbols) }
    }

    override func keyDown(with event: NSEvent) { press(event) }

    // Keys with ⌘ or ⌃ come here first, before the menu can use them.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown else { return false }
        press(event)
        return true
    }

    private func press(_ event: NSEvent) {
        guard !saved, !event.isARepeat else { return }
        let shortcut = Shortcut(event)
        if event.keyCode == 53, shortcut.modifiers.isEmpty { onDone?(); return }
        show(shortcut.parts)
        let keys = shortcut.parts.joined(separator: " ")
        if Hotkey.isTaken(shortcut) {
            warn("Your Mac already uses \(keys). Try another one.")
        } else if !shortcut.isSafe {
            warn("Other apps need \(keys). Add ⌃ or ⌥ too.")
        } else if onPick?(shortcut) != true {
            warn("Another app keeps \(keys) for itself. Try another one.")
        } else {
            saved = true
            title.stringValue = "Shortcut saved"
            tell("Press it anywhere to search.", Design.Color.textSecondary)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in self?.onDone?() }
        }
    }

    /// macOS keeps some shortcuts, such as ⌘Space, and opens its own window instead of passing them on.
    /// Then the island stops getting keys while ⌘ is still down.
    func keepsOpenAfterLosingKeys() -> Bool {
        guard !saved, !Shortcut.Modifiers(NSEvent.modifierFlags).isEmpty else { return false }
        warn("Your Mac already uses that one. Click here to try another.")
        return true
    }

    // MARK: Looks

    private func warn(_ text: String) { tell(text, Design.Color.warning) }

    private func tell(_ text: String, _ color: NSColor) {
        message.stringValue = text
        message.textColor = color
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
    }

    private func show(_ keys: [String]) {
        caps.forEach { $0.removeFromSuperview() }
        var x: CGFloat = 10
        caps = (keys.isEmpty ? ["", "", ""] : keys).map { key in
            let cap = KeyCap(key)
            cap.setFrameOrigin(NSPoint(x: x, y: 30))
            x += cap.frame.width + 6
            addSubview(cap)
            return cap
        }
    }

    private static func line(_ font: NSFont, _ color: NSColor) -> NSTextField {
        let label = NSTextField(labelWithString: "")
        label.font = font
        label.textColor = color
        return label
    }
}

/// A key on the keyboard, or an empty place for one.
private final class KeyCap: NSView {
    private let isEmpty: Bool

    init(_ key: String) {
        isEmpty = key.isEmpty
        let label = NSTextField(labelWithString: key)
        label.font = Design.Font.title
        label.textColor = Design.Color.text
        var size = label.intrinsicContentSize
        size.width = ceil(size.width) + 4 // the last letter is cut off without this
        super.init(frame: NSRect(x: 0, y: 0, width: max(40, size.width + 20), height: 40))
        label.setFrameOrigin(NSPoint(x: (frame.width - size.width) / 2, y: (40 - size.height) / 2))
        label.setFrameSize(size)
        addSubview(label)
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: Design.Radius.row, yRadius: Design.Radius.row)
        if isEmpty {
            shape.setLineDash([4, 3], count: 2, phase: 0)
            Design.Color.textSecondary.setStroke()
            shape.stroke()
        } else {
            Design.Color.fillHover.setFill()
            shape.fill()
        }
    }
}
