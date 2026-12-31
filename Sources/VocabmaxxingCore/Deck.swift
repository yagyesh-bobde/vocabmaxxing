/// Decides which word comes next. Every word is shown before a new deck is dealt.
/// A deck has two rounds: important words are in both, the others are split between them.
/// A word that was just shown rests for at least half a round, so it comes back after a long break.
public struct Deck: Equatable {
    public struct Card: Equatable {
        public let id: String
        public let important: Bool
        public let pictured: Bool

        public init(id: String, important: Bool, pictured: Bool = false) {
            self.id = id
            self.important = important
            self.pictured = pictured
        }
    }

    public static let repeats = 2
    static let history = 200
    /// One in three words has a picture, for as long as there are any left in the round.
    static let pictureEvery = 3
    /// With more new words than this, the rest of the deck is planned again instead of mixing them in.
    static let many = 100

    /// Card ids: what was shown, the current one, and what comes next.
    public private(set) var order: [String]
    public private(set) var position: Int

    public init(order: [String] = [], position: Int = 0) {
        self.order = order
        self.position = order.indices.contains(position) ? position : 0
    }

    public var current: String? { order.indices.contains(position) ? order[position] : nil }
    public var canGoBack: Bool { position > 0 }

    public mutating func advance(_ cards: [Card]) {
        guard !cards.isEmpty else { return }
        let last = current
        repeat {
            position += 1
            if position >= order.count {
                let shown = order.suffix(Self.history)
                position = shown.count
                order = shown + Self.deal(cards, after: order)
            }
        } while order[position] == last && cards.count > 1
    }

    public mutating func back() {
        if canGoBack { position -= 1 }
    }

    /// Drops the words still to come, so the next `sync` plans them again.
    public mutating func forgetUpcoming() {
        order = Array(order.prefix(position + 1))
    }

    /// Call after words were added, removed or switched on and off. Keeps the current word when it still exists.
    /// `resting` words don't come again, but the ones already shown stay, so you can go back to them.
    public mutating func sync(_ cards: [Card], resting: Set<String> = []) {
        let valid = Set(cards.map(\.id))
        let shown = order.prefix(position).filter { valid.contains($0) || resting.contains($0) }
        let now = current.flatMap { valid.contains($0) || resting.contains($0) ? [$0] : nil } ?? []
        order = shown + now + order.dropFirst(position + 1).filter(valid.contains)
        position = shown.count
        guard position < order.count else {
            order += Self.deal(cards, after: order)
            if position >= order.count { position = max(order.count - 1, 0) }
            return
        }
        // Mix new words into what is still to come.
        let known = Set(order)
        let new = cards.filter { !known.contains($0.id) }
        if new.count > Self.many {
            forgetUpcoming()
            order += Self.deal(cards, after: order)
            return
        }
        for card in new { order.insert(card.id, at: Int.random(in: (position + 1)...order.count)) }
    }

    /// `shown` is every word so far, the latest one last.
    static func deal(_ cards: [Card], after shown: [String]) -> [String] {
        let important = cards.filter(\.important).map(\.id)
        let lastShown = positions(in: shown)
        // The words that were not shown for the longest time go into the first round.
        let others = cards.filter { !$0.important }.map(\.id).shuffled()
            .sorted { (lastShown[$0] ?? -1) < (lastShown[$1] ?? -1) }
        let pictured = Set(cards.filter(\.pictured).map(\.id))
        guard !important.isEmpty else { return round(others, after: shown, pictured) }
        let half = others.count / 2
        let first = round(important + others[..<half], after: shown, pictured)
        return first + round(important + others[half...], after: shown + first, pictured)
    }

    /// Mixes the words, but holds back the ones shown a short time ago.
    private static func round(_ ids: [String], after shown: [String], _ pictured: Set<String>) -> [String] {
        let rest = ids.count / 2
        let lastShown = positions(in: shown)
        func readyAt(_ id: String) -> Int { lastShown[id].map { $0 + rest + 1 } ?? 0 }

        var plain: [String] = [], pictures: [String] = []
        func add(_ id: String) { if pictured.contains(id) { pictures.append(id) } else { plain.append(id) } }
        ids.filter { readyAt($0) <= shown.count }.forEach(add)
        var resting = ids.filter { readyAt($0) > shown.count }.sorted { readyAt($0) > readyAt($1) }
        var result: [String] = []
        while result.count < ids.count {
            while let next = resting.last, plain.isEmpty && pictures.isEmpty || readyAt(next) <= shown.count + result.count {
                add(next)
                resting.removeLast()
            }
            let picture = plain.isEmpty || !pictures.isEmpty && result.count % pictureEvery == 0
            result.append(picture ? takeRandom(&pictures) : takeRandom(&plain))
        }
        return result
    }

    private static func takeRandom(_ ids: inout [String]) -> String {
        ids.swapAt(Int.random(in: 0..<ids.count), ids.count - 1)
        return ids.removeLast()
    }

    private static func positions(in shown: [String]) -> [String: Int] {
        Dictionary(zip(shown, shown.indices), uniquingKeysWith: { $1 })
    }
}
