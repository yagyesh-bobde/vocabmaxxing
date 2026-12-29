import AppKit
import VocabmaxxingCore

/// The search in the island: a text field, and up to five words under it.
final class SearchView: NSView, IslandContent, NSTextFieldDelegate {
    var onResize: (() -> Void)?
    var onDone: (() -> Void)?
    var onEditWords: (() -> Void)?

    private static let width: CGFloat = 388
    private static let pad: CGFloat = 10
    private static let fieldHeight: CGFloat = 32

    private let finder: Finder
    private let field = NSTextField()
    private var below: [NSView] = []
    private var found: [WordSearch.Match] = []
    private var chosen = 0

    init(finder: Finder) {
        self.finder = finder
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: Self.fieldHeight))
        let icon = NSImageView(frame: NSRect(x: Self.pad, y: 8, width: 16, height: 16))
        icon.image = NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 14, weight: .medium))
        icon.contentTintColor = Design.Color.textSecondary
        addSubview(icon)

        let left = Self.pad + 16 + 8
        field.frame = NSRect(x: left, y: 6, width: Self.width - left - Self.pad, height: 20)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = Design.Font.input
        field.textColor = Design.Color.text
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.placeholderAttributedString = NSAttributedString(string: "Describe it in your own words", attributes: [
            .font: Design.Font.input, .foregroundColor: Design.Color.textSecondary,
        ])
        field.setAccessibilityLabel("Search words")
        field.delegate = self
        addSubview(field)
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    var firstKeyView: NSView { field }

    // MARK: Typing

    func controlTextDidChange(_ notification: Notification) {
        let question = field.stringValue
        guard !question.trimmingCharacters(in: .whitespaces).isEmpty else {
            finder.find("") { _ in } // forget the question before this one
            found = []
            return show([])
        }
        if !finder.isReady { show([Self.text("Reading your words…", Design.Font.small, Design.Color.textSecondary)]) }
        finder.find(question) { [weak self] in
            self?.found = $0
            self?.chosen = 0
            self?.showFound()
        }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(moveDown(_:)), #selector(insertTab(_:)): choose(chosen + 1)
        case #selector(moveUp(_:)), #selector(insertBacktab(_:)): choose(chosen - 1)
        case #selector(insertNewline(_:)): copyWord()
        case #selector(cancelOperation(_:)): onDone?()
        default: return false
        }
        return true
    }

    private func choose(_ index: Int) {
        guard found.indices.contains(index), index != chosen else { return }
        chosen = index
        showFound()
    }

    private func copyWord() {
        guard found.indices.contains(chosen) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(found[chosen].word.term, forType: .string)
        showFound(copied: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.onDone?() }
    }

    // MARK: Results

    private func showFound(copied: Bool = false) {
        guard !found.isEmpty else {
            let edit = PillButton("Edit Words…", target: self, action: #selector(editWords))
            edit.frame.size = edit.intrinsicContentSize
            return show([Self.text("No word fits that", Design.Font.title, Design.Color.text),
                         Self.text("Try other words, or add your own.", Design.Font.small, Design.Color.textSecondary), edit])
        }
        show(found.enumerated().map { index, match in
            ResultRow(match, open: index == chosen, copied: copied && index == chosen, width: Self.width) { [weak self] in self?.choose(index) }
        })
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: "\(found[chosen].word.term): \(found[chosen].word.meaning)", .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
    }

    /// Puts these under the text field.
    private func show(_ views: [NSView]) {
        below.forEach { $0.removeFromSuperview() }
        below = []
        var y = Self.fieldHeight
        if !views.isEmpty {
            let line = SurfaceView(Design.Color.hairline)
            line.frame = NSRect(x: 0, y: y + 8, width: Self.width, height: 1)
            below.append(line)
            y += 17
        }
        for view in views {
            let isRow = view is ResultRow
            if view is PillButton { y += 8 }
            view.setFrameOrigin(NSPoint(x: isRow ? 0 : Self.pad - (view is NSTextField ? 2 : 0), y: y + (isRow ? 0 : 2)))
            y += view.frame.height + (isRow ? 0 : 2)
            below.append(view)
        }
        below.forEach(addSubview)
        frame.size.height = y
        onResize?()
    }

    @objc private func editWords() {
        onDone?()
        onEditWords?()
    }

    private static func text(_ string: String, _ font: NSFont, _ color: NSColor) -> NSTextField {
        let label = NSTextField(labelWithString: string)
        label.font = font
        label.textColor = color
        label.sizeToFit()
        return label
    }
}

/// One word. The chosen one is open: it also shows the topic and the example.
private final class ResultRow: NSView {
    private static let pad: CGFloat = 10
    private let open: Bool
    private let onClick: () -> Void

    init(_ match: WordSearch.Match, open: Bool, copied: Bool, width: CGFloat, onClick: @escaping () -> Void) {
        self.open = open
        self.onClick = onClick
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 30))
        let word = match.word, inner = width - Self.pad * 2

        if open {
            let tag = TagView(copied ? "Copied" : match.topic, maxWidth: 150)
            tag.setFrameOrigin(NSPoint(x: width - Self.pad - tag.frame.width, y: Self.pad))
            addSubview(tag)
            var y = Self.pad
            y += add(word.term, Design.Font.title, Design.Color.text, lines: 2, width: inner - tag.frame.width - 8, y: y)
            if !word.meaning.isEmpty {
                y += add(word.meaning, Design.Font.small, Design.Color.textSecondary, lines: 3, width: inner, y: y + 2) + 2
            }
            if !word.example.isEmpty {
                let example = ExampleBox(word.example, width: inner)
                example.setFrameOrigin(NSPoint(x: Self.pad, y: y + 8))
                addSubview(example)
                y += example.frame.height + 8
            }
            frame.size.height = y + Self.pad
        } else {
            let line = NSMutableAttributedString(string: word.term, attributes: [
                .font: Design.Font.bodyStrong, .foregroundColor: Design.Color.text,
            ])
            line.append(NSAttributedString(string: "   " + word.meaning, attributes: [
                .font: Design.Font.small, .foregroundColor: Design.Color.textSecondary,
            ]))
            let label = NSTextField(labelWithString: "")
            label.attributedStringValue = line
            label.lineBreakMode = .byTruncatingTail
            label.cell?.truncatesLastVisibleLine = true
            let height = ceil(label.intrinsicContentSize.height)
            label.frame = NSRect(x: Self.pad - 2, y: (30 - height) / 2, width: inner + 4, height: height)
            addSubview(label)
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("\(word.term): \(word.meaning)")
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override func mouseDown(with event: NSEvent) { onClick() }
    override func accessibilityPerformPress() -> Bool { onClick(); return true }

    override func draw(_ dirtyRect: NSRect) {
        guard open else { return }
        Design.Color.fill.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: Design.Radius.box, yRadius: Design.Radius.box).fill()
    }

    /// Adds text that wraps, and returns its height.
    private func add(_ string: String, _ font: NSFont, _ color: NSColor, lines: Int, width: CGFloat, y: CGFloat) -> CGFloat {
        let label = IslandView.label(string, font, color, lines: lines)
        let height = ceil(label.sizeThatFits(NSSize(width: width + 4, height: .greatestFiniteMagnitude)).height)
        label.frame = NSRect(x: Self.pad - 2, y: y, width: width + 4, height: height)
        addSubview(label)
        return height
    }
}
