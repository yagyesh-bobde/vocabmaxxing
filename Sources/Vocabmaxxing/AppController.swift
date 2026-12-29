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
        finder.read(library.topics)
        let search = SearchView(finder: finder)
        search.onEditWords = { [weak self] in self?.editWords() }
        island.open(search)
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
        island.show(entry.word, topic: entry.topic, for: settings.popupSeconds)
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
