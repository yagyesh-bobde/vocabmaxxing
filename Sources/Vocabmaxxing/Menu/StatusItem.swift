import AppKit
import VocabmaxxingCore
import ServiceManagement

/// The text in the menu bar and the menu under it.
final class StatusItem: NSObject, NSMenuDelegate {
    private unowned let app: AppController
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var settings: Settings { app.settings }
    private var library: WordLibrary { app.library }

    init(app: AppController) {
        self.app = app
        super.init()
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        item.menu = menu
    }

    func refresh() {
        guard let button = item.button else { return }
        guard let word = library.current?.word else {
            button.image = nil
            button.title = "Vocabmaxxing"
            button.toolTip = "No words are switched on"
            button.setAccessibilityLabel("Vocabmaxxing, no words are switched on")
            return
        }
        button.title = settings.wordOnly ? word.term : ""
        button.image = settings.wordOnly ? nil : StackedLabel.image(for: word)
        button.toolTip = "\(word.term): \(word.meaning)"
        button.setAccessibilityLabel("\(word.term): \(word.meaning)")
    }

    // MARK: Menu (built only when opened)

    func menuNeedsUpdate(_ menu: NSMenu) {
        app.wordsChanged()
        menu.removeAllItems()

        let header = NSMenuItem()
        header.view = MenuHeader.view(for: library.current)
        menu.addItem(header)
        menu.addItem(.separator())

        add("Next Word", to: menu, enabled: library.current != nil) { $0.nextWord() }
        add("Previous Word", to: menu, enabled: library.canGoBack) { $0.previousWord() }
        add(settings.paused ? "Resume" : "Pause", to: menu) {
            $0.settings.paused.toggle()
            $0.restartTimer()
        }
        menu.addItem(.separator())

        settings.searchShortcut.show(on: add("Search Words…", to: menu) { $0.toggleSearch() })
        addTopics(to: menu)
        add("Edit Words…", to: menu) { $0.editWords() }
        menu.addItem(.separator())

        addChoices("Change Every", [5, 15, 20, 30, 60], current: settings.minutes, unit: "Minutes", to: menu) {
            $0.settings.minutes = $1
            $0.restartTimer()
        }
        addChoices("Popup Stays For", [3, 5, 10, 0], current: settings.popupSeconds, unit: "Seconds", to: menu) {
            $0.settings.popupSeconds = $1
            $0.popUp()
        }
        add("Search Shortcut…", to: menu) { $0.pickSearchShortcut() }
        add("Pop Sound", to: menu, on: !settings.silent) {
            $0.settings.silent.toggle()
            if !$0.settings.silent { $0.popUp() }
        }
        add("Word Only in Menu Bar", to: menu, on: settings.wordOnly) { [weak self] in
            $0.settings.wordOnly.toggle()
            self?.refresh()
        }
        add("Launch at Login", to: menu, on: SMAppService.mainApp.status == .enabled) { _ in LoginItem.toggle() }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Vocabmaxxing", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    private func addTopics(to menu: NSMenu) {
        let topics = NSMenu()
        topics.autoenablesItems = false
        for topic in library.topics {
            let on = library.isOn(topic.name)
            add("\(topic.name) (\(topic.words.count))", to: topics, on: on) { [weak self] app in
                app.library.setOn(topic.name, !on)
                self?.refresh()
            }
        }
        if library.topics.isEmpty { add("No topics yet", to: topics, enabled: false) { _ in } }
        menu.addItem(submenu("Topics", topics))
    }

    private func addChoices(_ title: String, _ choices: [Double], current: Double, unit: String, to menu: NSMenu,
                            pick: @escaping (AppController, Double) -> Void) {
        let options = NSMenu()
        for choice in choices {
            add(choice == 0 ? "Off" : "\(Int(choice)) \(unit)", to: options, on: choice == current) { pick($0, choice) }
        }
        menu.addItem(submenu(title, options))
    }

    private func submenu(_ title: String, _ menu: NSMenu) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        entry.submenu = menu
        return entry
    }

    @discardableResult
    private func add(_ title: String, to menu: NSMenu, on: Bool = false, enabled: Bool = true,
                     action: @escaping (AppController) -> Void) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: #selector(run(_:)), keyEquivalent: "")
        entry.target = self
        entry.state = on ? .on : .off
        entry.isEnabled = enabled
        entry.representedObject = action
        menu.addItem(entry)
        return entry
    }

    @objc private func run(_ sender: NSMenuItem) {
        (sender.representedObject as? (AppController) -> Void)?(app)
    }
}
