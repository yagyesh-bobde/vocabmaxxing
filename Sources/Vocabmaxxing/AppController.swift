import AppKit
import VocabmaxxingCore

/// Connects the pieces: a timer picks the next word, the menu bar and the island show it.
final class AppController: NSObject, NSApplicationDelegate {
    let settings = Settings()
    private(set) lazy var library = WordLibrary(settings: settings)
    private lazy var statusItem = StatusItem(app: self)
    private lazy var editor = EditorWindowController(library: library) { [weak self] in self?.wordsChanged() }
    private let island = Island()
    private let pop = Pop.makeSound()
    private let finder = Finder()
    private let hotkey = Hotkey()
    private var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make()
        statusItem.refresh()
        restartTimer()
        hotkey.onPress = { [weak self] in self?.toggleSearch() }
        hotkey.use(settings.searchShortcut)
    }

    // MARK: Search

    func toggleSearch() {
        if island.isInUse { return island.close() }
        wordsChanged()
        finder.read(library.topics, extras: library.extras, hidden: settings.hiddenTopics)
        let search = SearchView(finder: finder, library: library)
        search.onEditWords = { [weak self] in self?.editWords() }
        island.open(search) { [weak self] in self?.finder.restLater() }
    }

    func pickSearchShortcut() {
        let view = ShortcutView(now: settings.searchShortcut)
        hotkey.use(nil) // so the current keys can be pressed too
        view.onPick = { [weak self] shortcut in
            guard let self, self.hotkey.use(shortcut) else { return false }
            self.settings.searchShortcut = shortcut
            return true
        }
        island.open(view) { [weak self] in
            guard let self else { return }
            self.hotkey.use(self.settings.searchShortcut)
        }
    }

    // MARK: Words

    func nextWord() {
        library.next()
        showCurrentWord()
        restartTimer()
    }

    func previousWord() {
        library.previous()
        showCurrentWord()
        restartTimer()
    }

    /// The words or topics were edited, so the current word may be different or gone.
    func wordsChanged() {
        library.reloadIfChanged()
        statusItem.refresh()
    }

    /// Asks first, because the marks can't be brought back.
    func forgetSeenWords() {
        let count = library.seen.count
        let alert = NSAlert()
        alert.messageText = count == 1 ? "Show the seen word again?" : "Show all \(count) seen words again?"
        alert.informativeText = "This removes every “seen” mark. To bring back one word, find it with Search Words and click Seen."
        alert.addButton(withTitle: "Show Again")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        library.forgetSeen()
        wordsChanged()
    }

    func editWords() {
        editor.open()
    }

    private func showCurrentWord() {
        statusItem.refresh()
        popUp()
    }

    /// Shows the current word in the island, with a sound if that is on.
    func popUp() {
        // A search the user has open is more important than the next word.
        guard settings.popupSeconds > 0, !island.isInUse, let entry = library.current else { return }
        let seen = SeenButton(library.isSeen(entry.word.term)) { [weak self] in self?.library.setSeen(entry.word.term, $0) }
        island.show(entry.word, topic: entry.topic, picture: library.extras.pictures[entry.word.term.lowercased()], seen: seen, for: settings.popupSeconds)
        guard !settings.silent else { return }
        pop?.stop() // restart it if the last pop is still playing
        pop?.volume = 0.5
        pop?.play()
    }

    // MARK: Timer

    /// One timer with a wide tolerance, so macOS can group it with other work and save battery.
    func restartTimer() {
        timer?.invalidate()
        timer = nil
        guard !settings.paused else { return }
        let seconds = settings.minutes * 60
        let next = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] _ in
            self?.library.next()
            self?.showCurrentWord()
        }
        next.tolerance = seconds * 0.2
        timer = next
    }
}
