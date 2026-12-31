import AppKit
import VocabmaxxingCore

/// The Edit Words window: topics on the left, a table of words on the right. Every change saves right away.
final class EditorWindowController: NSWindowController, NSWindowDelegate {
    private let library: WordLibrary
    private let changed: () -> Void
    private let topicList = TopicListController()
    private let wordTable = WordTableController()

    init(library: WordLibrary, changed: @escaping () -> Void) {
        self.library = library
        self.changed = changed

        let split = NSSplitViewController()
        let sidebar = NSSplitViewItem(sidebarWithViewController: topicList)
        sidebar.minimumThickness = 230
        sidebar.maximumThickness = 320
        sidebar.canCollapse = false
        split.addSplitViewItem(sidebar)
        let detail = NSSplitViewItem(viewController: wordTable)
        detail.minimumThickness = 560
        split.addSplitViewItem(detail)

        let window = NSWindow(contentViewController: split)
        window.title = "Edit Words"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.setContentSize(NSSize(width: 1080, height: 600))
        window.contentMinSize = NSSize(width: 780, height: 380)
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("Editor")

        topicList.isOn = { [library] in library.isOn($0) }
        topicList.onToggle = { [weak self] name, on in
            self?.library.setOn([name], on)
            self?.changed()
        }
        topicList.onSelect = { [weak self] in self?.showTopic() }
        topicList.onAdd = { [weak self] in self?.addTopic() }
        topicList.onRename = { [weak self] in self?.renameTopic($0, to: $1) }
        topicList.onDelete = { [weak self] in self?.deleteTopic($0) }
        wordTable.isSeen = { [library] in library.isSeen($0) }
        wordTable.onSeen = { [weak self] term, seen in
            self?.library.setSeen(term, seen)
            self?.changed()
        }
        wordTable.onChange = { [weak self] in self?.save($0) }
        wordTable.onOpenFolder = { [library] in NSWorkspace.shared.open(library.store.folder) }
    }

    required init?(coder: NSCoder) { nil }

    func open() {
        library.reloadIfChanged()
        refresh(select: topicList.selected ?? library.current?.topic)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    /// The files may have been edited in another app meanwhile.
    func windowDidBecomeKey(_ notification: Notification) {
        // The timer or the menu may have read the new files already, so also look at what the table shows.
        let changedNow = library.reloadIfChanged()
        guard changedNow || !wordTable.shows(library.topics.first { $0.name == topicList.selected }) else { return }
        changed()
        refresh(select: topicList.selected)
    }

    func windowWillClose(_ notification: Notification) {
        window?.makeFirstResponder(nil) // finish the cell being typed in, so it is saved
    }

    // MARK: Topics

    private func refresh(select name: String?) {
        topicList.show(library.topics, select: name)
        showTopic()
    }

    private func showTopic() {
        let topic = library.topics.first { $0.name == topicList.selected }
        window?.subtitle = topic?.name ?? ""
        wordTable.show(topic)
    }

    private func addTopic() {
        let taken = Set(library.topics.map { $0.name.lowercased() })
        let name = (1...).lazy.map { $0 == 1 ? "New topic" : "New topic \($0)" }.first { !taken.contains($0.lowercased()) }!
        attempt {
            let created = try library.store.create(name)
            reload(select: created)
            topicList.editSelected()
        }
    }

    private func renameTopic(_ old: String, to new: String) {
        let wasOn = library.isOn(old)
        var name = old
        attempt { name = try library.store.rename(old, to: new) }
        if name != old {
            library.setOn([old], true) // forget the old name
            library.setOn([name], wasOn)
        }
        reload(select: name)
    }

    private func deleteTopic(_ name: String) {
        guard let window else { return }
        let alert = NSAlert()
        alert.messageText = "Delete “\(name)”?"
        alert.informativeText = "The topic and its words move to the Trash. You can put the file back from there."
        alert.addButton(withTitle: "Move to Trash").hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { [weak self] response in
            guard let self, response == .alertFirstButtonReturn else { return }
            self.attempt { try self.library.store.trash(name) }
            self.library.setOn([name], true) // a new topic with this name should start switched on
            self.reload(select: nil)
        }
    }

    // MARK: Saving

    private func save(_ topic: Topic) {
        attempt { try library.store.save(topic) }
        library.reloadIfChanged()
        changed()
        topicList.show(library.topics, select: topicList.selected)
    }

    private func reload(select name: String?) {
        library.reloadIfChanged()
        changed()
        refresh(select: name)
    }

    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch {
            let alert = NSAlert(error: error)
            if let window { alert.beginSheetModal(for: window) } else { alert.runModal() }
        }
    }
}
