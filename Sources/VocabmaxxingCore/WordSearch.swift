import Foundation
import NaturalLanguage

/// Knows which words are close in meaning.
public struct Meaning {
    /// Gets one lowercase word. Returns the words nearest to it, from 0 (nothing in common) to 1 (the same).
    public var near: (String) -> [String: Double]

    public init(near: @escaping (String) -> [String: Double]) {
        self.near = near
    }

    /// Apple's language data, which is part of macOS and works offline. Without it, search only matches letters.
    public static func apple() -> Meaning {
        let words = NLEmbedding.wordEmbedding(for: .english)
        return Meaning { word in
            autoreleasepool {
                let found = words?.neighbors(for: word, maximumCount: 1000) ?? []
                // Apple gives the length between two vectors of length 1. Turn it into how much they point the same way.
                return Dictionary(found.map { ($0.0, max(0, 1 - $0.1 * $0.1 / 2)) }, uniquingKeysWith: max)
            }
        }
    }
}

/// Finds a word, or a whole family of words, from a description in everyday language.
/// Not safe to use from two threads at once: Apple's language data crashes when that happens.
public final class WordSearch {
    public struct Match: Equatable {
        public let topic: String
        public let word: Word
    }

    /// Words that belong together, such as everything that opens on top of a screen.
    public struct Family: Equatable {
        public let name: String
        public let words: [Match]
    }

    public struct Found: Equatable {
        /// The best single words, best first.
        public var words: [Match] = []
        /// The families the question asks for, best first.
        public var families: [Family] = []
        /// The question names a family, such as "game styles", so the family matters more than the words.
        public var asksForFamily = false

        public init() {}
        public var isEmpty: Bool { words.isEmpty && families.isEmpty }
    }

    private struct Group {
        let name: String
        /// The words of its name, and of each other way to ask for it.
        let names: [[Int32]]
        let phrases: [[Int32]]
        var members: [Int32] = []
    }

    /// Below this, a match is noise. Found by comparing real questions with random letters.
    static let enough = 0.2
    /// The most a rare word in the question can count, compared to common ones.
    private static let rarest = 6.0

    private let meaning: Meaning
    private var matches: [Match] = []
    private var terms: [String] = []
    /// How much a word counts for being switched on or marked Repeat, when two fit equally well.
    private var bonus: [Float] = []
    /// The texts of entry `i` are `texts[entryStarts[i]..<entryStarts[i + 1]]`, and the words of a text are found the same way.
    /// Flat lists, because there are hundreds of thousands of words.
    private var entryStarts: [Int32] = [0]
    private var textStarts: [Int32] = [0]
    private var textWeights: [Float] = []
    private var tokens: [Int32] = []
    /// How much each word in `vocabulary` says. Rare words say more.
    private var rarities: [Float] = []
    /// Every different word in the entries, so each one is compared with the question only once.
    private var vocabulary: [String] = []
    private var places: [String: Int32] = [:]
    private var placesOfStem: [String: [Int32]] = [:]
    private var counts: [String: Int] = [:]
    private var groups: [Group] = []
    private var asked: [String: [Float]] = [:]

    public init(meaning: Meaning = .apple()) {
        self.meaning = meaning
    }

    /// Reads the words. `isOn` says whether a topic is switched on.
    public func load(_ topics: [Topic], extras: Extras = Extras(), isOn: (String) -> Bool = { _ in true }) {
        matches = []; terms = []; bonus = []; entryStarts = [0]; textStarts = [0]; textWeights = []; tokens = []; vocabulary = []; places = [:]
        placesOfStem = [:]; counts = [:]; groups = []; asked = [:]

        var stems: [String] = []
        func place(_ text: String) -> Int32 {
            if let place = places[text] { return place }
            let place = Int32(vocabulary.count), stem = Self.stem(text)
            places[text] = place
            vocabulary.append(text)
            stems.append(stem)
            placesOfStem[stem, default: []].append(place)
            return place
        }

        var number: [String: Int] = [:]
        for family in extras.families {
            // "Sheets and drawers" is asked for as "sheets" or as "drawers".
            let names = [family.name] + family.name.components(separatedBy: " and ")
            let phrases = (names + family.also.components(separatedBy: ";")).map { Self.useful(Self.words(in: $0)).map(place) }
            number[(family.isTopic ? "topic " : "family ") + family.name] = groups.count
            groups.append(Group(name: family.name, names: phrases.prefix(names.count).filter { !$0.isEmpty },
                                phrases: phrases.dropFirst(names.count).filter { !$0.isEmpty }))
        }

        var seen: Set<String> = []
        for topic in topics {
            let on = isOn(topic.name)
            // The user's own topics are families too, by their name.
            let topicGroup = number["topic " + topic.name] ?? groups.count
            if topicGroup == groups.count {
                groups.append(Group(name: topic.name, names: [Self.useful(Self.words(in: topic.name)).map(place)], phrases: []))
            }
            for word in topic.words {
                // The same word can be in two topics. Show it once, unless it means something else there.
                guard seen.insert("\(word.term)\t\(word.meaning)".lowercased()).inserted else { continue }
                let key = word.term.lowercased(), index = Int32(matches.count)
                groups[topicGroup].members.append(index)
                if let family = extras.familyOf[key], let group = number["family " + family] { groups[group].members.append(index) }

                var used: Set<String> = []
                func add(_ text: String, _ weight: Float) {
                    let words = Self.useful(Self.words(in: text)).map(place)
                    guard !words.isEmpty else { return }
                    tokens += words
                    used.formUnion(words.map { stems[Int($0)] })
                    textStarts.append(Int32(tokens.count))
                    textWeights.append(weight)
                }
                add(word.term, 1)
                add(word.meaning, 1)
                if word.short != word.meaning { add(word.short, 0.95) }
                (extras.hints[key] ?? "").components(separatedBy: ";").forEach { add($0, 0.95) }
                add(word.example, 0.4)
                for stem in used { counts[stem, default: 0] += 1 }
                entryStarts.append(Int32(textWeights.count))
                matches.append(Match(topic: topic.name, word: word))
                terms.append(Self.words(in: word.term).joined(separator: " "))
                bonus.append((on ? 0.04 : 0) + (word.important ? 0.03 : 0))
            }
        }
        groups.removeAll { $0.members.count < 2 }
        rarities = stems.map(rarity)
    }

    /// The best matches, best first. Empty when nothing fits.
    public func find(_ question: String, limit: Int = 8) -> Found {
        let all = Self.words(in: question)
        let typed = all.joined(separator: " ")
        var found = Found()
        guard !typed.isEmpty, !matches.isEmpty else { return found }
        let words = Self.useful(all).map { text -> (weight: Float, closeness: [Float]) in
            (rarity(Self.stem(text)), closeness(text))
        }
        let total = max(words.reduce(0) { $0 + $1.weight }, 0.001)

        // How well the question covers each word, to see how much of a text it is about.
        let covered = vocabulary.indices.map { place in words.reduce(Float(0)) { max($0, $1.closeness[place]) } }
        var scored: [(index: Int, score: Double)] = []
        var bestOfWord = [Float](repeating: 0, count: words.count)
        for index in matches.indices {
            for number in words.indices { bestOfWord[number] = 0 }
            var bestText: Float = 0
            for text in Int(entryStarts[index])..<Int(entryStarts[index + 1]) {
                let range = Int(textStarts[text])..<Int(textStarts[text + 1]), weight = textWeights[text]
                var said: Float = 0, about: Float = 0, asked: Float = 0
                for token in tokens[range] {
                    let rarity = rarities[Int(token)]
                    said += rarity
                    about += rarity * covered[Int(token)]
                }
                for number in words.indices {
                    var best: Float = 0
                    for token in tokens[range] { best = max(best, words[number].closeness[Int(token)]) }
                    bestOfWord[number] = max(bestOfWord[number], best * weight)
                    asked += words[number].weight * best
                }
                bestText = max(bestText, weight * asked / total * pow(about / said, 0.6))
            }
            var whole: Float = 0
            for number in words.indices { whole += words[number].weight * bestOfWord[number] }
            let sum = Double(whole / total + bestText) / 2 + Self.spelling(typed, terms[index])
            if sum >= Self.enough { scored.append((index, sum + Double(bonus[index]))) }
        }
        found.words = scored.sorted { ($1.score, $0.index) < ($0.score, $1.index) }.prefix(limit).map { matches[$0.index] }

        let score = Dictionary(uniqueKeysWithValues: scored.map { (Int32($0.index), $0.score) })
        var fitting = families(for: question)
        let best = scored.max { $0.score < $1.score }?.index ?? 0, namesWord = terms[best] == typed
        // Someone who types a word they know wants to see what is like it.
        if namesWord, let own = groups.filter({ $0.members.contains(Int32(best)) }).min(by: { $0.members.count < $1.members.count }),
           !fitting.prefix(4).contains(where: { $0.group.name == own.name }) {
            fitting.insert(Fit(group: own, score: 0), at: 0)
        }
        found.families = fitting.prefix(4).map { fit in
            // The words that fit the question first, the others in the order of their topic.
            let members = fit.group.members.enumerated().sorted {
                (score[$1.element] ?? 0, $0.offset) < (score[$0.element] ?? 0, $1.offset)
            }
            return Family(name: fit.group.name, words: members.map { matches[Int($0.element)] })
        }
        found.asksForFamily = !namesWord && (fitting.first?.score ?? 0) >= Self.namesFamily
        return found
    }

    private struct Fit {
        let group: Group
        let score: Double
        var size: Int { group.members.count }
    }

    /// The families a question asks for, best first. "Modals and sheets" asks for two.
    private func families(for question: String) -> [Fit] {
        var best: [String: Fit] = [:]
        let parts = question.lowercased().replacingOccurrences(of: " or ", with: ",").replacingOccurrences(of: " and ", with: ",")
            .replacingOccurrences(of: "&", with: ",").components(separatedBy: ",")
        for part in Set(parts + [question]) {
            let all = Self.useful(Self.words(in: part))
            let left = all.filter { !Self.askingWords.contains($0) }
            let words = (left.isEmpty ? all : left).map { (weight: rarity(Self.stem($0)), closeness: closeness($0)) }
            guard !words.isEmpty else { continue }
            let total = max(words.reduce(0) { $0 + $1.weight }, 0.001)
            for group in groups {
                let score = max(Self.fit(words, total, group.names) + 0.01, Self.fit(words, total, group.phrases))
                guard score >= Self.familyFits, score > best[group.name]?.score ?? 0 else { continue }
                best[group.name] = Fit(group: group, score: score)
            }
        }
        // Of two that fit equally well, the big one has more to look at.
        return best.values.sorted { ($0.score, $0.size, $1.group.name) > ($1.score, $1.size, $0.group.name) }
    }

    // MARK: Scores

    private func rarity(_ stem: String) -> Float {
        Float(min(log(1 + Double(matches.count) / Double(1 + counts[stem, default: 0])), Self.rarest))
    }

    /// Every word asked for has to be in one way to ask for the family.
    private static let familyFits = 0.76
    /// From here on the question is a name of the family.
    private static let namesFamily = 0.9

    private static func fit(_ words: [(weight: Float, closeness: [Float])], _ total: Float, _ phrases: [[Int32]]) -> Double {
        phrases.reduce(0) { best, phrase in
            let score = words.reduce(Float(0)) { sum, word in
                sum + word.weight * phrase.reduce(Float(0)) { max($0, word.closeness[Int($1)]) }
            } / total
            // "sheet" fits "bottom sheet", but it fits "sheet" better.
            return max(best, Double(score) - Double(max(0, phrase.count - words.count)) * 0.06)
        }
    }

    /// How close a word is to every word in `vocabulary`: 1 for the same word, less for a related one.
    private func closeness(_ text: String) -> [Float] {
        if let known = asked[text] { return known }
        var result = [Float](repeating: 0, count: vocabulary.count)
        for (word, closeness) in meaning.near(text) {
            if let place = places[word] { result[Int(place)] = Float(closeness * closeness) }
        }
        let stem = Self.stem(text)
        for same in SameMeaning.stems(like: stem) {
            for place in placesOfStem[same] ?? [] { result[Int(place)] = max(result[Int(place)], 0.8) }
        }
        if text.utf8.count > 2 { // still typing
            let start = Array(text.utf8)
            for (place, word) in vocabulary.enumerated() where word.utf8.starts(with: start) { result[place] = max(result[place], 0.9) }
        }
        for place in placesOfStem[stem] ?? [] { result[Int(place)] = 1 }
        if asked.count > 30 { asked = [:] }
        asked[text] = result
        return result
    }

    /// Someone who already knows the word, or the start of it, gets it first.
    private static func spelling(_ typed: String, _ term: String) -> Double {
        if typed == term { return 3 }
        if term.hasPrefix(typed) { return 2 }
        if (" " + term).contains(" " + typed) { return 1 }
        return 0
    }

    // MARK: Words

    /// Words that say nothing about the meaning.
    private static let filler = Set("""
        a an the to of in on at is it its be are was i me my you your we our they them their this that these those \
        and or but so if when while for with from by as do does did not no can could would should will what which who \
        how there here then than too very just some any thing things something someone up out off into have has had s \
        t re ll don make makes made get gets got want need like let lets put way
        """.split(separator: " ").map(String.init))

    /// "Types of buttons" asks for buttons.
    private static let askingWords: Set<String> = ["types", "type", "kinds", "kind", "sorts", "sort", "different", "examples", "ideas", "list", "all", "related", "terms"]

    static func words(in text: String) -> [String] {
        text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
    }

    private static func useful(_ words: [String]) -> [String] {
        let left = words.filter { !filler.contains($0) }
        return left.isEmpty ? words : left
    }

    /// Cuts common endings, so "stopping" and "stops" both match "stop".
    static func stem(_ word: String) -> String {
        var stem = word
        for ending in ["ing", "ed", "es", "s", "ly", "e"] where stem.count > ending.count + 2 && stem.hasSuffix(ending) {
            stem.removeLast(ending.count)
            break
        }
        if stem.count > 3, stem.last == stem.dropLast().last { stem.removeLast() }
        return stem
    }
}
