import AppKit
import VocabmaxxingCore

/// The sidebar. The checkbox decides if a topic's words are shown. Double-click a name to change it.
final class TopicListController: NSViewController, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    var isOn: (String) -> Bool = { _ in true }
    var onToggle: (String, Bool) -> Void = { _, _ in }
    var onSelect: () -> Void = {}
    var onAdd: () -> Void = {}
    var onRename: (String, String) -> Void = { _, _ in }
    var onDelete: (String) -> Void = { _ in }

    private let table = NSTableView()
    private let deleteButton = PillButton("Delete")
    private var topics: [Topic] = []
    private var refreshing = false

    var selected: String? { topics.indices.contains(table.selectedRow) ? topics[table.selectedRow].name : nil }

    override func loadView() {
        let column = NSTableColumn(identifier: .init("topic"))
        table.addTableColumn(column)
        table.headerView = nil
        table.style = .plain
        table.backgroundColor = .clear
        table.intercellSpacing = .zero
        table.rowHeight = 32
        table.allowsEmptySelection = true
        table.dataSource = self
        table.delegate = self
        table.setAccessibilityLabel("Topics")

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false

        let add = PillButton("New Topic", target: self, action: #selector(addTopic))
        deleteButton.target = self
        deleteButton.action = #selector(deleteTopic)
        let buttons = NSStackView(views: [add, deleteButton])
        buttons.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 12, right: 12)

        view = SurfaceView(Design.Color.sidebar)
        view.stack(scroll, above: buttons)
    }

    func show(_ topics: [Topic], select name: String?) {
        _ = view // make sure the table exists
        refreshing = true
        self.topics = topics
        table.reloadData()
        let row = topics.firstIndex { $0.name == name } ?? 0
        if topics.isEmpty { table.deselectAll(nil) } else { table.selectRowIndexes([row], byExtendingSelection: false) }
        refreshing = false
        deleteButton.isEnabled = !topics.isEmpty
    }

    func editSelected() {
        guard table.selectedRow >= 0 else { return }
        table.scrollRowToVisible(table.selectedRow)
        table.editColumn(0, row: table.selectedRow, with: nil, select: true)
    }

    @objc private func addTopic() { onAdd() }
    @objc private func deleteTopic() { selected.map(onDelete) }

    @objc private func toggle(_ sender: NSButton) {
        let row = table.row(for: sender)
        guard topics.indices.contains(row) else { return }
        onToggle(topics[row].name, sender.state == .on)
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { topics.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let topic = topics[row]
        let check = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggle(_:)))
        check.state = isOn(topic.name) ? .on : .off
        check.toolTip = "Show words from this topic"
        check.setAccessibilityLabel("Show words from \(topic.name)")
        let name = NSTextField.cell(topic.name)
        name.delegate = self
        let count = NSTextField(labelWithString: "\(topic.words.count)")
        count.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        count.textColor = Design.Color.textSecondary
        count.setContentCompressionResistancePriority(.required, for: .horizontal)
        count.setContentHuggingPriority(.required, for: .horizontal)
        check.setContentHuggingPriority(.required, for: .horizontal)

        let cell = NSTableCellView()
        cell.textField = name
        let row = NSStackView(views: [check, name, count])
        row.spacing = 6
        cell.fill(with: row, insets: NSEdgeInsets(top: 0, left: 16, bottom: 0, right: 16))
        return cell
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let view = QuietRowView()
        view.showsLine = false
        return view
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        deleteButton.isEnabled = selected != nil
        if !refreshing { onSelect() }
    }

    func controlTextDidEndEditing(_ notification: Notification) {
        guard let field = notification.object as? NSTextField else { return }
        let row = table.row(for: field)
        guard topics.indices.contains(row), field.stringValue != topics[row].name else { return }
        let old = topics[row].name, new = field.stringValue
        // Wait until the field has finished closing before the table is rebuilt.
        DispatchQueue.main.async { [weak self] in self?.onRename(old, new) }
    }
}
