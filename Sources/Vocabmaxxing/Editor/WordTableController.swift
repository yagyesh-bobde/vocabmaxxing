import AppKit
import VocabmaxxingCore

/// The words of one topic as an editable table.
final class WordTableController: NSViewController, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate {
    var onChange: (Topic) -> Void = { _ in }
    var onOpenFolder: () -> Void = {}
    var isSeen: (String) -> Bool = { _ in false }
    var onSeen: (String, Bool) -> Void = { _, _ in }

    private struct Column {
        let id, title: String
        let width: CGFloat
        let hint: String
        let path: WritableKeyPath<Word, String>
    }

    private static let columns = [
        Column(id: "word", title: "Word", width: 150, hint: "Word", path: \.term),
        Column(id: "meaning", title: "Meaning", width: 250, hint: "What it means", path: \.meaning),
        Column(id: "short", title: "Menu bar text", width: 150, hint: "Same as meaning", path: \.short),
        Column(id: "example", title: "Example", width: 230, hint: "Optional", path: \.example),
    ]
    private static let often = NSUserInterfaceItemIdentifier("often")
    private static let seen = NSUserInterfaceItemIdentifier("seen")

    private let table = NSTableView()
    private let search = NSSearchField()
    private let empty = NSTextField(labelWithString: "")
    private let addButton = PillButton("Add Word", primary: true)
    private let deleteButton = PillButton("Delete Word")
    private var topic: Topic?
    /// Indexes into `topic.words` that match the search.
    private var rows: [Int] = []

    override func loadView() {
        for column in Self.columns {
            let tableColumn = NSTableColumn(identifier: .init(column.id))
            tableColumn.headerCell = InsetHeaderCell(textCell: column.title)
            tableColumn.width = column.width
            tableColumn.minWidth = 80
            table.addTableColumn(tableColumn)
        }
        for (id, title, tip) in [(Self.often, "Repeat", "Show this word more often"), (Self.seen, "Seen", "Don't show this word again")] {
            let column = NSTableColumn(identifier: id)
            column.title = title
            column.headerToolTip = tip
            column.width = 54
            column.minWidth = 54
            column.maxWidth = 54
            table.addTableColumn(column)
        }
        table.rowHeight = 34
        table.style = .plain
        table.backgroundColor = Design.Color.surface
        table.intercellSpacing = .zero
        table.allowsMultipleSelection = true
        table.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        table.dataSource = self
        table.delegate = self
        table.setAccessibilityLabel("Words")

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = true
        scroll.autohidesScrollers = true

        empty.font = Design.Font.body
        empty.textColor = Design.Color.textSecondary
        empty.alignment = .center
        search.placeholderString = "Search words"
        search.delegate = self
        search.widthAnchor.constraint(equalToConstant: 200).isActive = true
        addButton.target = self
        addButton.action = #selector(addWord)
        deleteButton.target = self
        deleteButton.action = #selector(deleteWords)
        let folder = PillButton("Show Files", target: self, action: #selector(openFolder))
        folder.toolTip = "Open the folder of CSV files, to edit them in Numbers or Excel or to share them"
        let bar = NSStackView(views: [addButton, deleteButton, folder, NSView(), search])
        bar.edgeInsets = NSEdgeInsets(top: 10, left: 16, bottom: 12, right: 16)

        view = SurfaceView(Design.Color.surface)
        view.stack(scroll, above: bar)
        view.addSubview(empty)
        empty.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            empty.centerXAnchor.constraint(equalTo: scroll.centerXAnchor),
            empty.centerYAnchor.constraint(equalTo: scroll.centerYAnchor),
        ])
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        table.sizeToFit() // all columns visible without scrolling sideways
    }

    func show(_ topic: Topic?) {
        _ = view // make sure the table exists
        if topic?.name != self.topic?.name { search.stringValue = "" }
        if !shows(topic) { // undoing would bring back words from before the change
            view.window?.undoManager?.removeAllActions(withTarget: self)
        }
        self.topic = topic
        reload()
    }

    /// Whether the table has the same words. Blank new rows don't count.
    func shows(_ other: Topic?) -> Bool {
        topic?.name == other?.name && topic.map { Topic(name: $0.name, csv: $0.csv) } == other
    }

    private func reload() {
        let words = topic?.words ?? []
        let query = search.stringValue
        rows = words.indices.filter { index in
            query.isEmpty || Self.columns.contains { words[index][keyPath: $0.path].localizedCaseInsensitiveContains(query) }
        }
        table.reloadData()
        addButton.isEnabled = topic != nil
        deleteButton.isEnabled = table.selectedRow >= 0
        empty.isHidden = !rows.isEmpty
        empty.stringValue = topic == nil ? "Make a topic first. Click New Topic."
            : query.isEmpty ? "No words here yet. Click Add Word." : "No words match “\(query)”."
    }

    // MARK: Changes

    private func change(_ name: String, save: Bool = true, _ edit: (inout [Word]) -> Void) {
        guard var next = topic else { return }
        let before = next.words
        edit(&next.words)
        guard next.words != before else { return }
        view.window?.undoManager?.registerUndo(withTarget: self) { target in
            target.change(name) { $0 = before }
            target.reload()
        }
        view.window?.undoManager?.setActionName(name)
        topic = next
        if save { onChange(next) }
    }

    @objc private func addWord() {
        view.window?.makeFirstResponder(nil) // finish the cell being typed in first
        search.stringValue = ""
        // Blank rows are not saved until they have a word.
        change("Add Word", save: false) { $0.append(Word(term: "")) }
        reload()
        let row = rows.count - 1
        guard row >= 0 else { return }
        table.selectRowIndexes([row], byExtendingSelection: false)
        table.scrollRowToVisible(row)
        table.editColumn(0, row: row, with: nil, select: true)
    }

    @objc private func deleteWords() {
        view.window?.makeFirstResponder(nil)
        let doomed = Set(table.selectedRowIndexes.compactMap { rows.indices.contains($0) ? rows[$0] : nil })
        change("Delete Word") { words in
            words = words.enumerated().filter { !doomed.contains($0.offset) }.map(\.element)
        }
        table.deselectAll(nil)
        reload()
    }

    @objc private func toggleOften(_ sender: NSButton) {
        let row = table.row(for: sender)
        guard rows.indices.contains(row) else { return }
        change("Repeat") { $0[rows[row]].important = sender.state == .on }
    }

    @objc private func toggleSeen(_ sender: NSButton) {
        let row = table.row(for: sender)
        guard rows.indices.contains(row), let word = topic?.words[rows[row]] else { return }
        guard !word.term.isEmpty else { return sender.state = .off } // a new row
        onSeen(word.term, sender.state == .on)
    }

    @objc private func openFolder() { onOpenFolder() }

    func controlTextDidChange(_ notification: Notification) {
        if notification.object as? NSSearchField === search { reload() }
    }

    func controlTextDidEndEditing(_ notification: Notification) {
        guard let field = notification.object as? NSTextField, field !== search else { return }
        let row = table.row(for: field), column = table.column(for: field)
        guard rows.indices.contains(row), table.tableColumns.indices.contains(column),
              let path = Self.columns.first(where: { $0.id == table.tableColumns[column].identifier.rawValue })?.path
        else { return }
        let old = topic?.words[rows[row]].term ?? ""
        change("Edit Word") { $0[rows[row]][keyPath: path] = field.stringValue }
        // The mark belongs to the word, so it moves along when a mistake in it is fixed.
        if path == \.term, field.stringValue != old, !field.stringValue.isEmpty, isSeen(old) {
            onSeen(old, false)
            onSeen(field.stringValue, true)
        }
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? { QuietRowView() }

    func tableViewSelectionDidChange(_ notification: Notification) {
        deleteButton.isEnabled = table.selectedRow >= 0
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard let id = tableColumn?.identifier, let word = topic?.words[rows[row]] else { return nil }
        let cell = NSTableCellView()
        if id == Self.often {
            let check = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleOften(_:)))
            check.state = word.important ? .on : .off
            check.setAccessibilityLabel("Repeat \(word.term) more often")
            cell.center(check)
            return cell
        }
        if id == Self.seen {
            let check = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleSeen(_:)))
            check.state = isSeen(word.term) ? .on : .off
            check.setAccessibilityLabel("\(word.term) is seen")
            cell.center(check)
            return cell
        }
        guard let column = Self.columns.first(where: { $0.id == id.rawValue }) else { return nil }
        let field = NSTextField.cell(word[keyPath: column.path])
        field.placeholderString = column.hint
        field.toolTip = field.stringValue
        field.delegate = self
        field.setAccessibilityLabel(column.title)
        if column.id == "word" { field.font = Design.Font.button } else { field.textColor = Design.Color.textSecondary }
        cell.textField = field
        cell.fill(with: field, insets: NSEdgeInsets(top: 0, left: 10, bottom: 0, right: 10))
        return cell
    }
}
