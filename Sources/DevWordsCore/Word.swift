public struct Word: Equatable {
    public var term: String
    public var meaning: String
    /// A few words for the menu bar. Falls back to `meaning` when empty.
    public var short: String
    public var example: String
    /// Important words are shown more often.
    public var important: Bool

    public init(term: String, meaning: String = "", short: String = "", example: String = "", important: Bool = false) {
        self.term = term
        self.meaning = meaning
        self.short = short
        self.example = example
        self.important = important
    }

    public var menuBarText: String { short.isEmpty ? meaning : short }
}
