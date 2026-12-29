import XCTest
@testable import VocabmaxxingCore

final class TopicStoreTests: XCTestCase {
    private var root: URL!
    private var store: TopicStore!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        store = TopicStore(folder: root.appendingPathComponent("Topics"))
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    func testCreateSaveLoadRename() throws {
        let name = try store.create(" Cooking/Baking ")
        XCTAssertEqual(name, "Cooking-Baking")
        let before = store.fingerprint()
        try store.save(Topic(name: name, words: [Word(term: "fold", meaning: "mix gently")]))
        XCTAssertNotEqual(store.fingerprint(), before)
        XCTAssertEqual(try store.rename(name, to: "Food"), "Food")
        XCTAssertEqual(store.load(), [Topic(name: "Food", words: [Word(term: "fold", meaning: "mix gently")])])
        XCTAssertEqual(try store.rename("Food", to: "food"), "food")
        XCTAssertEqual(store.load().map(\.name), ["food"])
    }

    func testRejectsEmptyAndTakenNames() throws {
        _ = try store.create("A")
        _ = try store.create("B")
        XCTAssertThrowsError(try store.create("A"))
        XCTAssertThrowsError(try store.create(" . "))
        XCTAssertThrowsError(try store.rename("A", to: "B"))
        XCTAssertEqual(store.load().map(\.name), ["A", "B"])
    }

    func testStartersNeverOverwriteOrComeBack() throws {
        let starters = ["One": "word\nstarter\n", "Two": "word\nstarter\n"]
        try store.save(Topic(name: "One", words: [Word(term: "mine")]))

        let given = store.installStarters(starters, alreadyGiven: [])
        XCTAssertEqual(given, ["One", "Two"])
        XCTAssertEqual(store.load().map { $0.words.map(\.term) }, [["mine"], ["starter"]])

        try FileManager.default.removeItem(at: store.folder.appendingPathComponent("Two.csv"))
        _ = store.installStarters(starters, alreadyGiven: given)
        XCTAssertEqual(store.load().map(\.name), ["One"])
    }

    /// Checks the files that ship with the app.
    func testBundledTopicsAreClean() {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../Resources/Topics").standardizedFileURL
        let topics = TopicStore(folder: folder).load()
        XCTAssertFalse(topics.isEmpty)
        for topic in topics {
            let terms = topic.words.map { $0.term.lowercased() }
            XCTAssertEqual(terms.count, Set(terms).count, "\(topic.name) has a word twice")
            for word in topic.words {
                XCTAssertFalse(word.meaning.isEmpty, "\(word.term) has no meaning")
                XCTAssertFalse(word.example.isEmpty, "\(word.term) has no example")
                XCTAssertLessThanOrEqual(word.menuBarText.count, 28, "\(word.term): menu bar text is too long")
            }
        }
    }
}
