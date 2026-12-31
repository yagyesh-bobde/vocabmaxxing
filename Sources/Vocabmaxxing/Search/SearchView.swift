import AppKit
import VocabmaxxingCore

/// The search in the island: a text field, the words that fit on the left, and the chosen one with its picture on the right.
final class SearchView: NSView, IslandContent, NSTextFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    var onResize: (() -> Void)?
    var onDone: (() -> Void)?
    var onEditWords: (() -> Void)?

    private enum Row {
        case title(String)
        case word(WordSearch.Match)
    }

    private static let listWidth: CGFloat = 272
    private static let gap: CGFloat = 12
    private static let width = listWidth + gap + WordDetail.width
    private static let pad: CGFloat = 10
    private static let fieldHeight: CGFloat = 32
    private static let withPictures: CGFloat = 424, withoutPictures: CGFloat = 264
    /// The most height it can need.
    static let tallest = fieldHeight + 17 + withPictures
    /// Shown before anything is typed.
    private static let ideas = ["Game styles", "Lighting", "Modals and sheets", "Camera angles", "Color palettes"]

    private let finder: Finder
    private let library: WordLibrary
    private let field = NSTextField()
    private let line = SurfaceView(Design.Color.hairline)
    private let table = HoverTable()
    private let scroll = SlimScrollView()
    private var detail: WordDetail?
    private var message: [NSView] = []
    private var rows: [Row] = []
    private var chosen = -1

    init(finder: Finder, library: WordLibrary) {
        self.finder = finder
        self.library = library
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
        field.placeholderAttributedString = NSAttributedString(string: "Describe it, or name a kind of thing", attributes: [
            .font: Design.Font.input, .foregroundColor: Design.Color.textSecondary,
        ])
        field.setAccessibilityLabel("Search words")
        field.delegate = self
        addSubview(field)

        line.frame = NSRect(x: 0, y: Self.fieldHeight + 8, width: Self.width, height: 1)
        addSubview(line)

        table.addTableColumn(NSTableColumn(identifier: .init("word")))
        table.headerView = nil
        table.style = .plain
        table.backgroundColor = .clear
        table.intercellSpacing = .zero
        table.refusesFirstResponder = true // the text field keeps the keyboard
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(clicked)
        table.onRest = { [weak self] in self?.choose($0, scrolls: false) }
        table.setAccessibilityLabel("Words that fit")
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        scroll.automaticallyAdjustsContentInsets = false
        addSubview(scroll)
        showIdeas()
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    var firstKeyView: NSView { field }

    // MARK: Typing

    func controlTextDidChange(_ notification: Notification) { search() }

    private func search() {
        let question = field.stringValue
        guard !question.trimmingCharacters(in: .whitespaces).isEmpty else {
            finder.find("") { _ in } // forget the question before this one
            return showIdeas()
        }
        if !finder.isReady { showMessage([Self.text("Reading your words…", Design.Font.small, Design.Color.textSecondary)]) }
        finder.find(question) { [weak self] in self?.show($0) }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(moveDown(_:)), #selector(insertTab(_:)): step(1)
        case #selector(moveUp(_:)), #selector(insertBacktab(_:)): step(-1)
        case #selector(insertNewline(_:)): copyWord()
        case #selector(cancelOperation(_:)): onDone?()
        default: return false
        }
        return true
    }

    /// ⌘↩ marks the chosen word as seen.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "\r", let detail else {
            return super.performKeyEquivalent(with: event)
        }
        detail.seen.toggle()
        return true
    }

    private func step(_ by: Int) {
        var next = chosen + by
        while rows.indices.contains(next), case .title = rows[next] { next += by }
        choose(next, scrolls: true)
    }

    private func copyWord() {
        guard let word = match(at: chosen)?.word else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(word.term, forType: .string)
        detail?.showCopied()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.onDone?() }
    }

    // MARK: Results

    private func match(at index: Int) -> WordSearch.Match? {
        guard rows.indices.contains(index), case .word(let match) = rows[index] else { return nil }
        return match
    }

    private func picture(of match: WordSearch.Match) -> Extras.Picture? { library.extras.pictures[match.word.term.lowercased()] }

    private func show(_ found: WordSearch.Found) {
        guard !found.isEmpty else {
            let edit = PillButton("Edit Words…", target: self, action: #selector(editWords))
            edit.frame.size = edit.intrinsicContentSize
            return showMessage([Self.text("No word fits that", Design.Font.title, Design.Color.text),
                                Self.text("Try other words, or add your own.", Design.Font.small, Design.Color.textSecondary), edit])
        }
        rows = []
        var used: Set<String> = []
        func add(_ title: String?, _ words: [WordSearch.Match]) {
            let new = words.filter { used.insert("\($0.topic)\t\($0.word.term)").inserted }
            guard !new.isEmpty else { return }
            if let title { rows.append(.title(title)) }
            rows += new.map(Row.word)
        }
        /// Looks are easier to pick by eye, so the words with a picture come first.
        func family(_ family: WordSearch.Family) {
            let words = family.words
            add("\(family.name) · \(words.count)", words.filter { picture(of: $0) != nil } + words.filter { picture(of: $0) == nil })
        }
        if found.asksForFamily {
            found.families.forEach(family)
            add("Other words that fit", found.words)
        } else {
            add(nil, found.words)
            found.families.forEach(family)
        }

        clearMessage()
        chosen = -1
        table.reloadData()
        table.scrollRowToVisible(0)
        let hasPictures = rows.prefix(40).contains { if case .word(let match) = $0 { return picture(of: match) != nil } else { return false } }
        resize(hasPictures ? Self.withPictures : Self.withoutPictures)
        choose(rows.firstIndex { if case .word = $0 { return true } else { return false } } ?? 0, scrolls: false)
    }

    private func choose(_ index: Int, scrolls: Bool) {
        guard index != chosen, let match = match(at: index) else { return }
        chosen = index
        table.selectRowIndexes([index], byExtendingSelection: false)
        if scrolls { table.scrollRowToVisible(index == 1 ? 0 : index) }
        detail?.removeFromSuperview()
        let term = match.word.term
        let seen = SeenButton(library.isSeen(term)) { [weak self] in
            self?.library.setSeen(term, $0)
            self?.table.reloadData(forRowIndexes: [index], columnIndexes: [0])
        }
        let next = WordDetail(match, picture: picture(of: match), seen: seen, height: scroll.frame.height)
        next.setFrameOrigin(NSPoint(x: Self.listWidth + Self.gap, y: scroll.frame.minY))
        addSubview(next)
        detail = next
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: "\(term): \(match.word.meaning)", .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
    }

    @objc private func clicked() { choose(table.clickedRow, scrolls: false) }

    // MARK: Layout

    private func resize(_ height: CGFloat) {
        scroll.isHidden = false
        line.isHidden = false
        scroll.frame = NSRect(x: 0, y: Self.fieldHeight + 17, width: Self.listWidth, height: height)
        table.tableColumns[0].width = Self.listWidth
        frame.size.height = scroll.frame.maxY
        onResize?()
    }

    private func clearMessage() {
        message.forEach { $0.removeFromSuperview() }
        message = []
    }

    /// Text under the field instead of results.
    private func showMessage(_ views: [NSView]) {
        clearMessage()
        rows = []
        chosen = -1
        table.reloadData()
        detail?.removeFromSuperview()
        detail = nil
        scroll.isHidden = true
        line.isHidden = false
        var y = Self.fieldHeight + 17
        for view in views {
            if view is PillButton { y += 8 }
            view.setFrameOrigin(NSPoint(x: Self.pad - (view is NSTextField ? 2 : 0), y: y + 2))
            y += view.frame.height + 2
            addSubview(view)
        }
        message = views
        frame.size.height = y
        onResize?()
    }

    private func showIdeas() {
        let row = NSView(frame: NSRect(x: 0, y: 0, width: Self.width - Self.pad * 2, height: 28))
        var x: CGFloat = 0
        for idea in Self.ideas {
            let pill = PillButton(idea, target: self, action: #selector(useIdea(_:)))
            pill.frame = NSRect(origin: NSPoint(x: x, y: 0), size: pill.intrinsicContentSize)
            x = pill.frame.maxX + 8
            row.addSubview(pill)
        }
        showMessage([row])
    }

    @objc private func useIdea(_ sender: NSButton) {
        field.stringValue = sender.title
        window?.makeFirstResponder(field)
        field.currentEditor()?.selectedRange = NSRange(location: field.stringValue.utf16.count, length: 0)
        search()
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

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        guard let match = match(at: row) else { return 28 }
        return picture(of: match) == nil ? 30 : 56
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool { match(at: row) != nil }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? { ResultRow() }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let height = self.tableView(tableView, heightOfRow: row)
        let cell = NSView(frame: NSRect(x: 0, y: 0, width: Self.listWidth, height: height))
        guard let match = match(at: row) else {
            guard case .title(let title) = rows[row] else { return nil }
            let label = Self.text(title, Design.Font.tag, Design.Color.textSecondary)
            label.setFrameOrigin(NSPoint(x: Self.pad - 2, y: 5))
            cell.addSubview(label)
            return cell
        }
        var x = Self.pad
        if let picture = picture(of: match) {
            let image = Thumbnail(picture.after)
            image.setFrameOrigin(NSPoint(x: 6, y: 4))
            cell.addSubview(image)
            x = image.frame.maxX + 10
        }
        var room = Self.listWidth - x - Self.pad
        if library.isSeen(match.word.term) {
            let check = NSImageView(frame: NSRect(x: Self.listWidth - Self.pad - 12, y: (height - 12) / 2, width: 12, height: 12))
            check.image = NSImage(systemSymbolName: "checkmark", accessibilityDescription: "Seen")?
                .withSymbolConfiguration(.init(pointSize: 10, weight: .semibold))
            check.contentTintColor = Design.Color.textSecondary
            cell.addSubview(check)
            room -= 18
        }
        let label = Self.text(match.word.term, Design.Font.bodyStrong, Design.Color.text)
        label.lineBreakMode = .byTruncatingTail
        label.frame = NSRect(x: x - 2, y: (height - label.frame.height) / 2, width: room + 4, height: label.frame.height)
        cell.addSubview(label)
        cell.setAccessibilityLabel("\(match.word.term): \(match.word.meaning)")
        return cell
    }
}

/// Its scroll bar lies over the list, even when macOS is set to always show scroll bars. The list has no room to give away.
private final class SlimScrollView: NSScrollView {
    override var scrollerStyle: NSScroller.Style { get { .overlay } set {} }
}

/// Tells when the mouse rests on a row for a moment. On the way to the picture the mouse crosses other rows, and those don't count.
private final class HoverTable: NSTableView {
    var onRest: ((Int) -> Void)?
    private var waiting: Timer?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.filter { $0.owner === self }.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseMoved(with event: NSEvent) {
        let row = row(at: convert(event.locationInWindow, from: nil))
        waiting?.invalidate()
        waiting = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: false) { [weak self] _ in self?.onRest?(row) }
    }

    override func mouseExited(with event: NSEvent) { waiting?.invalidate() }
}

private final class ResultRow: NSTableRowView {
    override var isEmphasized: Bool { get { false } set {} }
    override func drawBackground(in dirtyRect: NSRect) {}
    override func drawSelection(in dirtyRect: NSRect) {
        Design.Color.fillHover.setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 0, dy: 1), xRadius: Design.Radius.row, yRadius: Design.Radius.row).fill()
    }
}

/// A small picture that fades in when it was read.
private final class Thumbnail: NSView {
    init(_ name: String) {
        super.init(frame: NSRect(x: 0, y: 0, width: 72, height: 48))
        wantsLayer = true
        layer?.cornerRadius = Design.Radius.thumbnail
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        layer?.contentsGravity = .resizeAspectFill
        layer?.backgroundColor = Design.Color.pictureEdge.cgColor
        Pictures.shared.small(name) { [weak self] in self?.layer?.contents = $0 }
    }

    required init?(coder: NSCoder) { nil }
}

/// Everything about one word.
private final class WordDetail: NSView {
    static let width: CGFloat = 372
    let seen: SeenButton
    private let topic: String
    private var pill: TagView

    init(_ match: WordSearch.Match, picture: Extras.Picture?, seen: SeenButton, height: CGFloat) {
        self.seen = seen
        topic = match.topic
        pill = TagView(match.topic, maxWidth: Self.width - seen.frame.width - 8)
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: height))
        let word = match.word
        var y: CGFloat = 0
        if let picture {
            let view = PictureView(picture, term: word.term, width: Self.width)
            addSubview(view)
            y = view.frame.height + 10
        }
        y += add(word.term, Design.Font.title, Design.Color.text, lines: picture == nil ? 2 : 1, y: y)
        if !word.meaning.isEmpty {
            y += add(word.meaning, Design.Font.small, Design.Color.textSecondary, lines: picture == nil ? 4 : 2, y: y + 2) + 2
        }
        let foot = height - pill.frame.height
        if !word.example.isEmpty {
            let example = ExampleBox(word.example, width: Self.width, lines: picture == nil ? 4 : 2)
            if y + 10 + example.frame.height + 8 <= foot {
                example.setFrameOrigin(NSPoint(x: 0, y: y + 10))
                addSubview(example)
            }
        }
        pill.setFrameOrigin(NSPoint(x: 0, y: foot))
        seen.setFrameOrigin(NSPoint(x: Self.width - seen.frame.width, y: foot))
        addSubview(pill)
        addSubview(seen)
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    func showCopied() {
        let copied = TagView("Copied", maxWidth: 100)
        copied.setFrameOrigin(pill.frame.origin)
        pill.removeFromSuperview()
        addSubview(copied)
        pill = copied
    }

    /// Adds text that wraps, and returns its height.
    private func add(_ string: String, _ font: NSFont, _ color: NSColor, lines: Int, y: CGFloat) -> CGFloat {
        let label = IslandView.label(string, font, color, lines: lines)
        let height = ceil(label.sizeThatFits(NSSize(width: Self.width + 4, height: .greatestFiniteMagnitude)).height)
        label.frame = NSRect(x: -2, y: y, width: Self.width + 4, height: height)
        addSubview(label)
        return height
    }
}
