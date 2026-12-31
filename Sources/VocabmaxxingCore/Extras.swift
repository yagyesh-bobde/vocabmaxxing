/// What the app knows about its own words, next to what is in the topic files. Kept apart, so the user's files stay simple.
public struct Extras: Equatable {
    /// A group of words people look for together, such as everything that opens on top of a screen.
    public struct Family: Equatable {
        public let name: String
        /// Everyday ways to ask for it, separated by ";".
        public let also: String
        /// A family of words, or a whole topic.
        public let isTopic: Bool

        public init(name: String, also: String, isTopic: Bool = false) {
            self.name = name
            self.also = also
            self.isTopic = isTopic
        }
    }

    public struct Picture: Equatable {
        public let after: String
        /// The same scene without the thing the word describes. Empty when there is nothing to compare.
        public let before: String
    }

    public struct TopicInfo: Equatable {
        public let group: String
        public let startsOn: Bool
    }

    /// More everyday ways to describe a word, by lowercase term.
    public private(set) var hints: [String: String] = [:]
    /// The family of a word, by lowercase term.
    public private(set) var familyOf: [String: String] = [:]
    public private(set) var families: [Family] = []
    public private(set) var topics: [String: TopicInfo] = [:]
    public private(set) var pictures: [String: Picture] = [:]

    /// words: `word,also,family`. families: `family,also`. topics: `topic,group,on,also`. pictures: `word,picture,before`.
    public init(words: String = "", families: String = "", topics: String = "", pictures: String = "") {
        func rows(_ csv: String, _ width: Int) -> [[String]] {
            CSV.parse(csv).dropFirst().map { $0 + Array(repeating: "", count: max(0, width - $0.count)) }
        }
        for row in rows(words, 3) {
            hints[row[0].lowercased()] = row[1]
            if !row[2].isEmpty { familyOf[row[0].lowercased()] = row[2] }
        }
        self.families = rows(families, 2).map { Family(name: $0[0], also: $0[1]) }
        for row in rows(topics, 4) {
            self.topics[row[0]] = TopicInfo(group: row[1], startsOn: row[2] == "yes")
            self.families.append(Family(name: row[0], also: row[3], isTopic: true))
        }
        for row in rows(pictures, 3) { self.pictures[row[0].lowercased()] = Picture(after: row[1], before: row[2]) }
    }
}
