import XCTest
@testable import VocabmaxxingCore

final class CSVTests: XCTestCase {
    func testRoundTripKeepsSpecialCharacters() {
        let rows = [["a,b", "say \"hi\"", "two\nlines"], ["é…", "", "x;y"]]
        XCTAssertEqual(CSV.parse(CSV.encode(rows)), rows)
    }

    func testReadsWindowsLineEndingsAndByteOrderMark() {
        XCTAssertEqual(CSV.parse("\u{FEFF}word,meaning\r\nhi,hello\r\n\r\n"), [["word", "meaning"], ["hi", "hello"]])
    }

    func testReadsSemicolonFiles() {
        XCTAssertEqual(CSV.parse("word;meaning\nhi;hello, you"), [["word", "meaning"], ["hi", "hello, you"]])
    }

    func testTopicReadsColumnsInAnyOrder() {
        let topic = Topic(name: "T", csv: "Meaning,Word,Important\ngreeting,hi,YES\nno word,,\n")
        XCTAssertEqual(topic.words, [Word(term: "hi", meaning: "greeting", important: true)])
    }

    func testTopicWorksWithoutHeader() {
        XCTAssertEqual(Topic(name: "T", csv: "hi,greeting").words, [Word(term: "hi", meaning: "greeting")])
    }

    func testTopicRoundTripSkipsBlankWords() {
        let word = Word(term: "a, b", meaning: "m", short: "s", example: "\"e\"", important: true)
        let topic = Topic(name: "T", words: [word, Word(term: " ")])
        XCTAssertEqual(Topic(name: "T", csv: topic.csv).words, [word])
    }

    func testMenuBarTextFallsBackToMeaning() {
        XCTAssertEqual(Word(term: "a", meaning: "long").menuBarText, "long")
        XCTAssertEqual(Word(term: "a", meaning: "long", short: "s").menuBarText, "s")
    }
}
