import AppKit

/// The example, drawn like a prompt box. The round button copies it.
final class ExampleBox: NSView {
    private static let button: CGFloat = 26
    private static let pad = (left: CGFloat(14), right: CGFloat(7), y: CGFloat(7))
    private let text: String
    private let copyButton = FirstClickButton()

    init(_ text: String, width: CGFloat, lines: Int = 4) {
        self.text = text
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = Design.Font.small
        label.textColor = Design.Color.textSecondary
        label.isSelectable = false
        label.maximumNumberOfLines = lines
        label.cell?.truncatesLastVisibleLine = true
        let labelWidth = width - Self.pad.left - Self.pad.right - Self.button - 8
        let labelHeight = ceil(label.sizeThatFits(NSSize(width: labelWidth, height: .greatestFiniteMagnitude)).height)
        let height = max(labelHeight + 6, Self.button) + Self.pad.y * 2
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: height))

        label.frame = NSRect(x: Self.pad.left - 2, y: (height - labelHeight) / 2, width: labelWidth + 2, height: labelHeight)
        addSubview(label)
        copyButton.frame = NSRect(x: width - Self.pad.right - Self.button, y: Self.pad.y, width: Self.button, height: Self.button)
        copyButton.isBordered = false
        copyButton.imagePosition = .imageOnly
        copyButton.target = self
        copyButton.action = #selector(copyText)
        copyButton.toolTip = "Copy example"
        copyButton.wantsLayer = true
        copyButton.layer?.cornerRadius = Self.button / 2
        look(symbol: "doc.on.doc", label: "Copy example", fill: .white, tint: .black)
        addSubview(copyButton)
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: Design.Radius.box, yRadius: Design.Radius.box)
        Design.Color.fill.setFill()
        shape.fill()
        Design.Color.hairline.setStroke()
        shape.stroke()
    }

    @objc private func copyText() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        look(symbol: "checkmark", label: "Copied", fill: Design.Color.accent, tint: .white)
    }

    private func look(symbol: String, label: String, fill: NSColor, tint: NSColor) {
        copyButton.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)?
            .withSymbolConfiguration(.init(pointSize: 11, weight: .semibold))
        copyButton.contentTintColor = tint
        copyButton.layer?.backgroundColor = fill.cgColor
        copyButton.setAccessibilityLabel(label)
    }
}

/// The island never becomes the active window, so the first click has to count.
private final class FirstClickButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
