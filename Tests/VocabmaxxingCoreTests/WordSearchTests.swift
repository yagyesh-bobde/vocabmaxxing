import NaturalLanguage
import XCTest
@testable import VocabmaxxingCore

final class WordSearchTests: XCTestCase {
    private static let resources = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("../../Resources").standardizedFileURL

    /// A Mac without Apple's language data.
    private let noData = Meaning(word: { _ in nil }, sentence: { _ in nil })

    private func find(_ question: String, in words: [Word], hints: [String: String] = [:]) -> [String] {
        let search = WordSearch(meaning: noData)
        search.load([Topic(name: "Mine", words: words)], hints: hints)
        return search.find(question).map(\.word.term)
    }

    func testMatchesLettersWithoutLanguageData() {
        let words = [Word(term: "al dente", meaning: "cooked but still firm"), Word(term: "fold", meaning: "mix gently")]
        XCTAssertEqual(find("al d", in: words), ["al dente"])
        XCTAssertEqual(find("DENTE", in: words), ["al dente"])
        XCTAssertEqual(find("mixing gently", in: words), ["fold"])
        XCTAssertEqual(find("cooked fir", in: words), ["al dente"])
    }

    func testTheWordItselfComesFirst() {
        let words = [Word(term: "mocking bird", meaning: "a bird"), Word(term: "stub", meaning: "a mock, a mock"), Word(term: "mock", meaning: "a fake")]
        XCTAssertEqual(find("mock", in: words).first, "mock")
    }

    func testKnowsEverydayWordsForTheSameThing() {
        let words = [Word(term: "interruptible", meaning: "can be reversed midway"), Word(term: "fold", meaning: "mix gently")]
        XCTAssertEqual(find("halfway", in: words), ["interruptible"])
    }

    func testUsesHints() {
        XCTAssertEqual(find("lego", in: [Word(term: "Composition", meaning: "join parts")], hints: ["composition": "like lego"]), ["Composition"])
    }

    func testNothingFits() {
        let words = [Word(term: "fold", meaning: "mix gently")]
        for question in ["", "  ", "?!", "xqzt", "the"] { XCTAssertEqual(find(question, in: words), []) }
        XCTAssertEqual(find("fold", in: []), [])
    }

    func testShowsAWordInTwoTopicsOnce() {
        let search = WordSearch(meaning: noData)
        let same = Word(term: "trade-off", meaning: "gain one, lose one")
        search.load([Topic(name: "A", words: [same]), Topic(name: "B", words: [same, Word(term: "trade-off", meaning: "a swap")])])
        XCTAssertEqual(search.find("trade-off").map(\.topic), ["A", "B"])
    }

    func testReadsOnlyNewMeaningsAgain() {
        var read: [String] = []
        let search = WordSearch(meaning: Meaning(word: { _ in nil }, sentence: { read.append($0); return [1, 0] }))
        search.load([Topic(name: "A", words: [Word(term: "a", meaning: "one")])])
        search.load([Topic(name: "A", words: [Word(term: "a", meaning: "one"), Word(term: "b", meaning: "two")])])
        XCTAssertEqual(read, ["one", "two"])
    }

    func testEveryIncludedWordHasEverydayWords() throws {
        let hints = try includedHints()
        let terms = Set(includedTopics().flatMap(\.words).map { $0.term.lowercased() })
        XCTAssertEqual(terms.subtracting(hints.keys), [], "add these to Resources/Everyday words.csv")
        XCTAssertEqual(Set(hints.keys).subtracting(terms), [], "these are not in any topic")
    }

    /// 100 questions in everyday language, written by someone who had not seen how search works.
    func testFindsTheRightWordFromADescription() throws {
        try XCTSkipIf(NLEmbedding.wordEmbedding(for: .english) == nil || NLEmbedding.sentenceEmbedding(for: .english) == nil,
                      "This Mac has no English language data")
        let search = WordSearch()
        search.load(includedTopics(), hints: try includedHints())
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Questions/everyday.tsv")
        let questions = try String(contentsOf: file, encoding: .utf8).split(separator: "\n").map { $0.components(separatedBy: "\t") }
        var first = 0, missed: [String] = []
        for question in questions {
            let right = question[1].components(separatedBy: "|"), found = search.find(question[0]).map(\.word.term)
            if let best = found.first, right.contains(best) { first += 1 }
            if !found.contains(where: right.contains) { missed.append("\(question[0]) (\(question[1]))") }
        }
        print("First: \(first) of \(questions.count). Not in the first five: \(missed)")
        XCTAssertGreaterThanOrEqual(first, questions.count * 75 / 100)
        XCTAssertLessThanOrEqual(missed.count, questions.count / 10, "\(missed)")
        for unrelated in ["pizza with extra cheese", "football match on sunday", "weather tomorrow", "guitar lessons"] {
            XCTAssertEqual(search.find(unrelated).map(\.word.term), [])
        }
    }

    private func includedTopics() -> [Topic] { TopicStore(folder: Self.resources.appendingPathComponent("Topics")).load() }

    private func includedHints() throws -> [String: String] {
        WordSearch.hints(csv: try String(contentsOf: Self.resources.appendingPathComponent("Everyday words.csv"), encoding: .utf8))
    }
}
