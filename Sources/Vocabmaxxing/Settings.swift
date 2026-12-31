import Foundation
import VocabmaxxingCore

/// Everything the app remembers between launches, apart from the words.
final class Settings {
    private let store = UserDefaults.standard

    var minutes: Double {
        get { positive("minutes") ?? 20 }
        set { store.set(newValue, forKey: "minutes") }
    }

    /// How long the popup stays open. 0 turns it off.
    var popupSeconds: Double {
        get { store.object(forKey: "popupSeconds") as? Double ?? 5 }
        set { store.set(newValue, forKey: "popupSeconds") }
    }

    var paused: Bool {
        get { store.bool(forKey: "paused") }
        set { store.set(newValue, forKey: "paused") }
    }

    var silent: Bool {
        get { store.bool(forKey: "silent") }
        set { store.set(newValue, forKey: "silent") }
    }

    var wordOnly: Bool {
        get { store.bool(forKey: "wordOnly") }
        set { store.set(newValue, forKey: "wordOnly") }
    }

    /// Opens the search from any app.
    var searchShortcut: Shortcut {
        get { store.string(forKey: "searchShortcut").flatMap(Shortcut.init(saved:)) ?? .standard }
        set { store.set(newValue.saved, forKey: "searchShortcut") }
    }

    /// Topics that are switched off. New topics start switched on.
    var hiddenTopics: Set<String> {
        get { strings("hiddenTopics") }
        set { store.set(newValue.sorted(), forKey: "hiddenTopics") }
    }

    /// Starter topics already copied, so a deleted one does not come back.
    var givenStarters: Set<String> {
        get { strings("givenStarters") }
        set { store.set(newValue.sorted(), forKey: "givenStarters") }
    }

    /// Which version of the included words was copied last.
    var starters: String {
        get { store.string(forKey: "starters") ?? "" }
        set { store.set(newValue, forKey: "starters") }
    }

    /// Up to version 1.2 the word order was kept here. Now it has its own file.
    var oldOrder: [String] {
        get { store.stringArray(forKey: "deck") ?? [] }
        set { store.set(newValue.isEmpty ? nil : newValue, forKey: "deck") }
    }

    var position: Int {
        get { store.integer(forKey: "deckPosition") }
        set { store.set(newValue, forKey: "deckPosition") }
    }

    /// True when the saved words were planned by version 1.1 or older, which showed the same words close together.
    var hasOldOrder: Bool {
        get { !store.bool(forKey: "spreadOut") }
        set { store.set(!newValue, forKey: "spreadOut") }
    }

    private func positive(_ key: String) -> Double? {
        let value = store.double(forKey: key)
        return value > 0 ? value : nil
    }

    private func strings(_ key: String) -> Set<String> { Set(store.stringArray(forKey: key) ?? []) }
}
