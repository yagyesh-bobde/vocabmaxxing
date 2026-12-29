/// Decides which word comes next. Every word is shown before a new deck is shuffled.
/// Important words come in small groups, and each group is shown a few times before the next one starts.
public struct Deck: Equatable {
    public struct Card: Equatable {
        public let id: String
        public let important: Bool

        public init(id: String, important: Bool) {
            self.id = id
            self.important = important
        }
    }

    public static let repeats = 3
    public static let groupSize = 8
    static let history = 200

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
                order = shown + Self.deal(cards, after: last)
            }
        } while order[position] == last && cards.count > 1
    }

    public mutating func back() {
        if canGoBack { position -= 1 }
    }

    /// Call after words were added, removed or switched on and off. Keeps the current word when it still exists.
    public mutating func sync(_ cards: [Card]) {
        let valid = Set(cards.map(\.id))
        let shown = order.prefix(position).filter(valid.contains)
        order = shown + order.dropFirst(position).filter(valid.contains)
        position = shown.count
        guard position < order.count else {
            order += Self.deal(cards, after: order.last)
            if position >= order.count { position = max(order.count - 1, 0) }
            return
        }
        // Mix new words into what is still to come.
        let known = Set(order)
        for card in cards where !known.contains(card.id) {
            order.insert(card.id, at: Int.random(in: (position + 1)...order.count))
        }
    }

    static func deal(_ cards: [Card], after last: String?) -> [String] {
        let important = cards.filter(\.important).map(\.id).shuffled()
        let others = cards.filter { !$0.important }.map(\.id).shuffled()
        let rounds = max((important.count + groupSize - 1) / groupSize * repeats, 1)
        var deck: [String] = []
        for round in 0..<rounds {
            let start = min(round / repeats * groupSize, important.count)
            let group = important[start..<min(start + groupSize, important.count)]
            let filler = others[(others.count * round / rounds)..<(others.count * (round + 1) / rounds)]
            var next = (group + filler).shuffled()
            if next.count > 1, next.first == deck.last ?? last { next.swapAt(0, next.count - 1) }
            deck += next
        }
        return deck
    }
}
