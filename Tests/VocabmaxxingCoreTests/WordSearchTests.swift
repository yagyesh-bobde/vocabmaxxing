import NaturalLanguage
import XCTest
@testable import VocabmaxxingCore

final class WordSearchTests: XCTestCase {
    private static let resources = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("../../Resources").standardizedFileURL

    /// A Mac without Apple's language data.
    private let noData = Meaning(near: { _ in [:] })

    private func find(_ question: String, in words: [Word], extras: Extras = Extras()) -> [String] {
        let search = WordSearch(meaning: noData)
        search.load([Topic(name: "Mine", words: words)], extras: extras)
        return search.find(question).words.map(\.word.term)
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
        XCTAssertEqual(find("lego", in: [Word(term: "Composition", meaning: "join parts")], extras: Extras(words: "word,also\nComposition,like lego\n")), ["Composition"])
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
        XCTAssertEqual(search.find("trade-off").words.map(\.topic), ["A", "B"])
    }

    private static let sheets = Extras(
        words: "word,also,family\nmodal,must answer first,Popups and sheets\nbottom sheet,slides up,Popups and sheets\ntoast,small note,Popups and sheets\n",
        families: "family,also\nPopups and sheets,modal; sheet; popup\n",
        topics: "topic,group,on,also\nLooks,Art,yes,game style; image style\n")

    func testFindsTheWholeFamily() {
        let search = WordSearch(meaning: noData)
        let parts = Topic(name: "Parts", words: ["modal", "bottom sheet", "toast", "slider"].map { Word(term: $0) })
        let looks = Topic(name: "Looks", words: ["pixel art", "watercolor"].map { Word(term: $0) })
        search.load([parts, looks], extras: Self.sheets)

        for question in ["sheets", "popup", "modal and sheets"] {
            let found = search.find(question)
            XCTAssertEqual(found.families.first?.name, "Popups and sheets", question)
            XCTAssertEqual(Set(found.families[0].words.map(\.word.term)), ["modal", "bottom sheet", "toast"])
        }
        XCTAssertEqual(search.find("modal").words.first?.word.term, "modal")
        XCTAssertFalse(search.find("modal").asksForFamily, "the word itself comes first")
        for question in ["game styles", "image style", "looks"] {
            let found = search.find(question)
            XCTAssertEqual(found.families.first?.words.map(\.word.term), ["pixel art", "watercolor"], question)
            XCTAssertTrue(found.asksForFamily)
        }
        XCTAssertEqual(search.find("slider").families.map(\.name), ["Parts"], "no family, so the words of its topic")
        XCTAssertEqual(search.find("toast").families.map(\.name), ["Popups and sheets"], "a word shows what is like it")
    }

    func testYourOwnTopicIsAFamily() {
        let search = WordSearch(meaning: noData)
        search.load([Topic(name: "Cooking", words: [Word(term: "fold"), Word(term: "sear")])])
        XCTAssertEqual(search.find("cooking").families.first?.words.count, 2)
    }

    func testWordsThatAreSwitchedOnComeFirst() {
        let search = WordSearch(meaning: noData)
        search.load([Topic(name: "A", words: [Word(term: "x", meaning: "a drum")]), Topic(name: "B", words: [Word(term: "y", meaning: "the drum")])],
                    isOn: { $0 == "B" })
        XCTAssertEqual(search.find("drum").words.map(\.word.term), ["y", "x"])
    }

    func testEveryIncludedWordHasEverydayWordsAndAFamily() throws {
        let extras = try includedExtras()
        let terms = Set(includedTopics().flatMap(\.words).map { $0.term.lowercased() })
        XCTAssertEqual(terms.subtracting(extras.hints.keys), [], "add these to Resources/Everyday words.csv")
        XCTAssertEqual(Set(extras.hints.keys).subtracting(terms), [], "these are not in any topic")
        XCTAssertEqual(terms.subtracting(extras.familyOf.keys), [], "these have no family")
        let names = Set(extras.families.filter { !$0.isTopic }.map(\.name))
        XCTAssertEqual(Set(extras.familyOf.values).symmetricDifference(names), [], "Resources/Families.csv has to list every family that is used")
        XCTAssertEqual(Set(includedTopics().map(\.name)).symmetricDifference(extras.topics.keys), [], "Resources/Topic groups.csv has to list every topic")
    }

    func testEveryPictureExists() throws {
        let extras = try includedExtras()
        let terms = Set(includedTopics().flatMap(\.words).map { $0.term.lowercased() })
        let files = try FileManager.default.contentsOfDirectory(atPath: Self.resources.appendingPathComponent("Pictures").path)
        let used = Set(extras.pictures.values.flatMap { [$0.after, $0.before] }.filter { !$0.isEmpty }.map { $0 + ".avif" })
        XCTAssertEqual(Set(extras.pictures.keys).subtracting(terms), [], "pictures for words that are not in any topic")
        XCTAssertEqual(used.symmetricDifference(files.filter { $0.hasSuffix(".avif") }), [])
    }

    /// What people asked for in their own words has to open the right family.
    func testFindsIncludedFamilies() throws {
        let search = try includedSearch()
        for (question, right) in [("game styles", "Visual styles"), ("image style", "Visual styles"), ("art style", "Visual styles"),
                                  ("lighting", "Photography and light"), ("camera angles", "Camera angles and viewpoints"), ("popup", "Popups and dialogs")] {
            XCTAssertEqual(search.find(question).families.first?.name, right, question)
        }
        for (question, terms) in [("modal", ["bottom sheet", "popover", "drawer"]), ("sheets", ["bottom sheet", "modal"]),
                                  ("modal and sheets", ["bottom sheet", "popover"])] {
            let found = search.find(question)
            let all = Set((found.words + found.families.flatMap(\.words)).map { $0.word.term.lowercased() })
            XCTAssertTrue(all.isSuperset(of: terms), "\(question): \(all.sorted())")
        }
    }

    /// Questions in everyday language, written by people who had not seen how search works.
    /// With 26,000 words there are many that nearly fit, so the right one can't always be first.
    func testFindsTheRightWordFromADescription() throws { try check("everyday", first: 0.5, shown: 0.7) }

    func testFindsNewerWordsFromADescription() throws { try check("more", first: 0.3, shown: 0.55) }

    private func check(_ name: String, first: Double, shown: Double) throws {
        let search = try includedSearch()
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Questions/\(name).tsv")
        let questions = try String(contentsOf: file, encoding: .utf8).split(separator: "\n").map { $0.components(separatedBy: "\t") }
        var best = 0, missed: [String] = []
        for question in questions {
            let right = question[1].lowercased().components(separatedBy: "|")
            let found = search.find(question[0]).words.map { $0.word.term.lowercased() }
            if let top = found.first, right.contains(top) { best += 1 }
            if !found.contains(where: right.contains) { missed.append("\(question[0]) (\(question[1]))") }
        }
        print("\(name): first \(best), shown \(questions.count - missed.count) of \(questions.count). Missed: \(missed)")
        XCTAssertGreaterThanOrEqual(Double(best), Double(questions.count) * first)
        XCTAssertGreaterThanOrEqual(Double(questions.count - missed.count), Double(questions.count) * shown)
    }

    func testRandomLettersFindNothing() throws {
        let search = try includedSearch()
        for noise in ["xqzt", "asdf jkl", "qwerty flurb", "zzzz"] { XCTAssertTrue(search.find(noise).isEmpty, noise) }
    }

    private func includedTopics() -> [Topic] { TopicStore(folder: Self.resources.appendingPathComponent("Topics")).load() }

    /// Reading all words takes a moment, so the tests share it.
    private static var shared: WordSearch?

    private func includedSearch() throws -> WordSearch {
        try XCTSkipIf(NLEmbedding.wordEmbedding(for: .english) == nil, "This Mac has no English language data")
        if let search = Self.shared { return search }
        let search = WordSearch(), extras = try includedExtras()
        search.load(includedTopics(), extras: extras) { extras.topics[$0]?.startsOn ?? true }
        Self.shared = search
        return search
    }

    private func includedExtras() throws -> Extras {
        func text(_ name: String) throws -> String {
            try String(contentsOf: Self.resources.appendingPathComponent(name + ".csv"), encoding: .utf8)
        }
        return Extras(words: try text("Everyday words"), families: try text("Families"), topics: try text("Topic groups"), pictures: try text("Pictures"))
    }
}
