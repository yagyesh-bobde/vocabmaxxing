import VocabmaxxingCore
import Foundation

/// The topics on disk, plus which word is showing now.
final class WordLibrary {
    struct Entry {
        let topic: String
        let word: Word
    }

    let store: TopicStore
    let extras: Extras
    private(set) var topics: [Topic] = []
    private(set) var seen: Set<String>
    private let settings: Settings
    private var deck: Deck
    private var cards: [Deck.Card] = []
    private var entries: [String: Entry] = [:]
    private var fingerprint = ""
    private let orderFile, seenFile: LineFile
    private var savedOrder: [String] = []

    init(settings: Settings) {
        self.settings = settings
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Vocabmaxxing")
        store = TopicStore(folder: support.appendingPathComponent("Topics"))
        orderFile = LineFile(support.appendingPathComponent("Order.txt"))
        seenFile = LineFile(support.appendingPathComponent("Seen words.txt"))
        seen = Set((seenFile.read() ?? []).map { $0.lowercased() })
        extras = Extras(words: Self.text("EverydayWords"), families: Self.text("Families"), topics: Self.text("TopicGroups"), pictures: Self.text("Pictures"))

        savedOrder = orderFile.exists ? orderFile.read() ?? [] : settings.oldOrder
        deck = Deck(order: savedOrder, position: settings.position)
        if settings.hasOldOrder {
            deck.forgetUpcoming()
            settings.hasOldOrder = false
        }
        installStarters(LineFile(support.appendingPathComponent("Given words.txt")))
        reload()
        if settings.oldOrder != [] {
            orderFile.write(deck.order)
            settings.oldOrder = []
        }
    }

    /// Copies the words that come with the app, and later the ones that are new in an update.
    private func installStarters(_ givenFile: LineFile) {
        // scripts/build.sh packs Resources/Topics into this one file.
        guard let file = Bundle.main.url(forResource: "Topics", withExtension: "plist") else { return }
        let version = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
        let stamp = "\(version?.fileSize ?? 0) \(version?.contentModificationDate?.timeIntervalSince1970 ?? 0)"
        guard stamp != settings.starters || !givenFile.exists,
              let starters = NSDictionary(contentsOf: file) as? [String: String] else { return }

        let before = settings.givenStarters
        // Up to version 1.2 the app did not write down which words it gave.
        guard let known = givenFile.read() else { return }
        let words = givenFile.exists ? known : before.isEmpty ? [] : Self.text("FirstWords", "txt").split(separator: "\n").map(String.init)
        let (topics, written) = store.installStarters(starters, alreadyGiven: before)
        settings.givenStarters = topics
        settings.hiddenTopics.formUnion(written.filter { extras.topics[$0]?.startsOn == false })
        let (given, isDone) = store.addNewWords(starters, to: topics, written: written, givenWords: Set(words))
        if givenFile.write(given.sorted()), isDone { settings.starters = stamp }
    }

    private static func text(_ name: String, _ type: String = "csv") -> String {
        Bundle.main.url(forResource: name, withExtension: type).flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
    }

    var current: Entry? { deck.current.flatMap { entries[$0] } }
    var canGoBack: Bool { deck.canGoBack }
    /// There are words, but all of them are marked as seen.
    var sawEverything: Bool { cards.isEmpty && !entries.isEmpty }

    func isOn(_ topic: String) -> Bool { !settings.hiddenTopics.contains(topic) }

    func setOn(_ names: [String], _ on: Bool) {
        if on { settings.hiddenTopics.subtract(names) } else { settings.hiddenTopics.formUnion(names) }
        rebuild()
    }

    func next() {
        reloadIfChanged()
        if cards.isEmpty { deck = Deck() } else { deck.advance(cards) }
        saveDeck()
    }

    func previous() {
        deck.back()
        saveDeck()
    }

    // MARK: Seen

    func isSeen(_ term: String) -> Bool { seen.contains(term.lowercased()) }

    /// A seen word is not shown again. Search still finds it.
    func setSeen(_ term: String, _ on: Bool) {
        if on { seen.insert(term.lowercased()) } else { seen.remove(term.lowercased()) }
        seenFile.write(seen.sorted())
        rebuild()
    }

    func forgetSeen() {
        seen = []
        seenFile.write([])
        rebuild()
    }

    // MARK: Files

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
        var resting: Set<String> = []
        for topic in topics where isOn(topic.name) {
            for word in topic.words {
                let id = "\(topic.name)\t\(word.term)", term = word.term.lowercased()
                guard entries.updateValue(Entry(topic: topic.name, word: word), forKey: id) == nil else { continue }
                if seen.contains(term) {
                    resting.insert(id)
                } else {
                    cards.append(Deck.Card(id: id, important: word.important, pictured: extras.pictures[term] != nil))
                }
            }
        }
        deck.sync(cards, resting: resting)
        saveDeck()
    }

    private func saveDeck() {
        settings.position = deck.position
        guard deck.order != savedOrder else { return }
        savedOrder = deck.order
        orderFile.write(savedOrder)
    }
}
