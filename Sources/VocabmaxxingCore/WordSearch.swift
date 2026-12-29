import Accelerate
import Foundation
import NaturalLanguage

/// Turns text into lists of numbers that are close together when the meaning is close.
public struct Meaning {
    /// `word` gets one lowercase word, `sentence` gets a short text. Both return nil when they don't know it.
    public var word: (String) -> [Double]?
    public var sentence: (String) -> [Double]?

    public init(word: @escaping (String) -> [Double]?, sentence: @escaping (String) -> [Double]?) {
        self.word = word
        self.sentence = sentence
    }

    /// Apple's language data, which is part of macOS and works offline. Without it, search only matches letters.
    public static func apple() -> Meaning {
        let words = NLEmbedding.wordEmbedding(for: .english)
        let sentences = NLEmbedding.sentenceEmbedding(for: .english)
        return Meaning(word: { words?.vector(for: $0) }, sentence: { sentences?.vector(for: $0) })
    }
}

/// Finds a word from a description in everyday language.
/// Not safe to use from two threads at once: Apple's language data crashes when that happens.
public final class WordSearch {
    public struct Match: Equatable {
        public let topic: String
        public let word: Word
    }

    private struct Entry {
        let match: Match
        let term: String
        /// Places in `vocabulary`, and how much each word counts here.
        let tokens: [(place: Int, weight: Double)]
        let texts: [String]
    }

    private struct Known {
        let text: String
        let stem: String
        let vector: [Float]
    }

    /// Below this, the best match is a guess. Found by comparing real questions with unrelated ones.
    static let enough = 0.55
    /// The most a rare word in the question can count, compared to common ones.
    private static let rarest = 3.0

    private let meaning: Meaning
    private var entries: [Entry] = []
    /// Every different word in the entries, so each one is compared with the question only once.
    private var vocabulary: [Known] = []
    private var counts: [String: Int] = [:]
    private var wordVectors: [String: [Float]] = [:]
    private var textVectors: [String: [Float]] = [:]

    public init(meaning: Meaning = .apple()) {
        self.meaning = meaning
    }

    /// Reads the words. The first time takes about a second. Later only new and changed meanings are read.
    /// `hints` has more everyday ways to describe a word, by lowercase term.
    public func load(_ topics: [Topic], hints: [String: String] = [:]) {
        var seen: Set<String> = []
        var places: [String: Int] = [:]
        vocabulary = []
        func place(_ text: String) -> Int {
            if let place = places[text] { return place }
            places[text] = vocabulary.count
            vocabulary.append(Known(text: text, stem: Self.stem(text), vector: vector(text)))
            return vocabulary.count - 1
        }
        entries = topics.flatMap { topic in
            topic.words.compactMap { word -> Entry? in
                // The same word can be in two topics. Show it once, unless it means something else there.
                guard seen.insert("\(word.term)\t\(word.meaning)".lowercased()).inserted else { return nil }
                let fields: [(text: String, weight: Double)] = [
                    (word.term, 1), (word.meaning, 1), (word.short, 0.9), (word.example, 0.4),
                    (hints[word.term.lowercased()] ?? "", 0.9),
                ]
                var tokens: [(place: Int, weight: Double)] = []
                for field in fields {
                    for text in Self.useful(Self.words(in: field.text)) { tokens.append((place(text), field.weight)) }
                }
                return Entry(match: Match(topic: topic.name, word: word), term: Self.words(in: word.term).joined(separator: " "),
                             tokens: tokens,
                             texts: Array(Set([word.meaning, word.short].filter { !$0.isEmpty })))
            }
        }
        counts = [:]
        for entry in entries {
            for stem in Set(entry.tokens.map { vocabulary[$0.place].stem }) { counts[stem, default: 0] += 1 }
        }
        let texts = Set(entries.flatMap(\.texts))
        textVectors = textVectors.filter { texts.contains($0.key) }
        for text in texts where textVectors[text] == nil {
            textVectors[text] = autoreleasepool { Self.unit(meaning.sentence(text)) }
        }
    }

    /// The best matches, best first. Empty when nothing fits.
    public func find(_ question: String, limit: Int = 5) -> [Match] {
        let all = Self.words(in: question)
        let typed = all.joined(separator: " ")
        guard !typed.isEmpty else { return [] }
        let asked = Self.useful(all).map { text -> (weight: Double, known: Bool, closeness: [Double]) in
            let stem = Self.stem(text), vector = vector(text)
            let rarity = log(1 + Double(entries.count) / Double(1 + counts[stem, default: 0]))
            return (weight: min(rarity, Self.rarest), known: !vector.isEmpty,
                    closeness: vocabulary.map { Self.closeness(text, stem, vector, $0) })
        }
        let total = asked.reduce(0) { $0 + $1.weight }
        let whole = asked.contains(where: \.known) ? autoreleasepool { Self.unit(meaning.sentence(question.lowercased())) } : []

        let scored = entries.enumerated().compactMap { index, entry -> (index: Int, score: Double)? in
            var score = asked.reduce(0) { sum, word in
                sum + word.weight * (entry.tokens.map { word.closeness[$0.place] * $0.weight }.max() ?? 0)
            } / max(total, 0.001)
            score += 0.5 * (entry.texts.map { Self.dot(textVectors[$0] ?? [], whole) }.max() ?? 0)
            score += Self.spelling(typed, entry.term)
            return score >= Self.enough ? (index, score) : nil
        }
        return scored.sorted { ($1.score, $0.index) < ($0.score, $1.index) }.prefix(limit).map { entries[$0.index].match }
    }

    /// Reads "Resources/Everyday words.csv".
    public static func hints(csv: String) -> [String: String] {
        let rows = CSV.parse(csv).dropFirst().filter { $0.count > 1 }
        return Dictionary(rows.map { ($0[0].lowercased(), $0[1]) }, uniquingKeysWith: { first, _ in first })
    }

    // MARK: Scores

    /// 1 for the same word, less for a related one.
    private static func closeness(_ text: String, _ stem: String, _ vector: [Float], _ other: Known) -> Double {
        if stem == other.stem { return 1 }
        if text.count > 2, other.text.hasPrefix(text) { return 0.9 } // still typing
        if SameMeaning.has(stem, other.stem) { return 0.8 }
        return pow(max(0, dot(vector, other.vector)), 2)
    }

    /// Someone who already knows the word, or the start of it, gets it first.
    private static func spelling(_ typed: String, _ term: String) -> Double {
        if typed == term { return 3 }
        if term.hasPrefix(typed) { return 2 }
        if (" " + term).contains(" " + typed) { return 1 }
        return 0
    }

    /// Empty for a word Apple's data does not know.
    private func vector(_ word: String) -> [Float] {
        let known = wordVectors[word] ?? Self.unit(meaning.word(word))
        wordVectors[word] = known
        return known
    }

    private static func unit(_ vector: [Double]?) -> [Float] {
        guard let vector else { return [] }
        let length = vDSP.sumOfSquares(vector).squareRoot()
        return length > 0 ? vDSP.doubleToFloat(vDSP.divide(vector, length)) : []
    }

    private static func dot(_ a: [Float], _ b: [Float]) -> Double {
        a.count == b.count && !a.isEmpty ? Double(vDSP.dot(a, b)) : 0
    }

    // MARK: Words

    /// Words that say nothing about the meaning.
    private static let filler = Set("""
        a an the to of in on at is it its be are was i me my you your we our they them their this that these those \
        and or but so if when while for with from by as do does did not no can could would should will what which who \
        how there here then than too very just some any thing things something someone up out off into have has had s \
        t re ll don make makes made get gets got want need like let lets put way
        """.split(separator: " ").map(String.init))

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
