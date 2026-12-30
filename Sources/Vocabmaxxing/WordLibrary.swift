import VocabmaxxingCore
import Foundation

/// The topics on disk, plus which word is showing now.
final class WordLibrary {
    struct Entry {
        let topic: String
        let word: Word
    }

    let store: TopicStore
    private(set) var topics: [Topic] = []
    private let settings: Settings
    private var deck: Deck
    private var cards: [Deck.Card] = []
    private var entries: [String: Entry] = [:]
    private var fingerprint = ""

    /// Starter topics that wait until the user switches them on.
    private static let startsHidden: Set<String> = ["Clear thinking", "Everyday vocabulary", "Money and business"]

    init(settings: Settings) {
        self.settings = settings
        deck = Deck(order: settings.order, position: settings.position)
        if settings.hasOldOrder {
            deck.forgetUpcoming()
            settings.hasOldOrder = false
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        store = TopicStore(folder: support.appendingPathComponent("Vocabmaxxing/Topics"))

        // scripts/build.sh packs Resources/Topics into this one file.
        if let file = Bundle.main.url(forResource: "Topics", withExtension: "plist"),
           let starters = NSDictionary(contentsOf: file) as? [String: String] {
            let before = settings.givenStarters
            let given = store.installStarters(starters, alreadyGiven: before)
            if given != before {
                settings.givenStarters = given
                settings.hiddenTopics.formUnion(given.subtracting(before).intersection(Self.startsHidden))
            }
        }
        reload()
    }

    var current: Entry? { deck.current.flatMap { entries[$0] } }
    var canGoBack: Bool { deck.canGoBack }

    func isOn(_ topic: String) -> Bool { !settings.hiddenTopics.contains(topic) }

    func setOn(_ topic: String, _ on: Bool) {
        if on { settings.hiddenTopics.remove(topic) } else { settings.hiddenTopics.insert(topic) }
        rebuild()
    }

    func next() {
        reloadIfChanged()
        deck.advance(cards)
        saveDeck()
    }

    func previous() {
        deck.back()
        saveDeck()
    }

    /// Picks up edits made in the editor, Numbers, Excel or a text editor. Returns whether anything changed.
    @discardableResult
    func reloadIfChanged() -> Bool {
        guard store.fingerprint() != fingerprint else { return false }
        reload()
        return true
    }

    private func reload() {
        fingerprint = store.fingerprint()
        topics = store.load()
        rebuild()
    }

    private func rebuild() {
        cards = []
        entries = [:]
        for topic in topics where isOn(topic.name) {
            for word in topic.words {
                let id = "\(topic.name)\t\(word.term)"
                guard entries.updateValue(Entry(topic: topic.name, word: word), forKey: id) == nil else { continue }
                cards.append(Deck.Card(id: id, important: word.important))
            }
        }
        deck.sync(cards)
        saveDeck()
    }

    private func saveDeck() {
        settings.order = deck.order
        settings.position = deck.position
    }
}
