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

        let (given, written) = store.installStarters(starters, alreadyGiven: [])
        XCTAssertEqual(given, ["One", "Two"])
        XCTAssertEqual(written, ["Two"])
        XCTAssertEqual(store.load().map { $0.words.map(\.term) }, [["mine"], ["starter"]])

        try FileManager.default.removeItem(at: store.folder.appendingPathComponent("Two.csv"))
        _ = store.installStarters(starters, alreadyGiven: given)
        XCTAssertEqual(store.load().map(\.name), ["One"])
    }

    func testNewWordsJoinATopicTheUserAlreadyHas() throws {
        let mine = "word;note;meaning\nold;keep me;my own meaning"
        try FileManager.default.createDirectory(at: store.folder, withIntermediateDirectories: true)
        try mine.write(to: store.folder.appendingPathComponent("One.csv"), atomically: true, encoding: .utf8)
        let starters = ["One": "word,meaning\nold,starter meaning\ndeleted,gone\nnew,\"fresh; really\"\n", "Two": "word\nx\n"]

        let (given, isDone) = store.addNewWords(starters, to: ["One"], givenWords: [TopicStore.key("One", "old"), TopicStore.key("One", "Deleted")])
        let text = try String(contentsOf: store.folder.appendingPathComponent("One.csv"), encoding: .utf8)
        XCTAssertEqual(text, mine + "\nnew;;\"fresh; really\"\n")
        XCTAssertTrue(isDone)
        XCTAssertEqual(given, Set(["old", "deleted", "new"].map { TopicStore.key("One", $0) }))

        try store.save(Topic(name: "One", words: []))
        XCTAssertEqual(store.addNewWords(starters, to: ["One"], givenWords: given).given, given)
        XCTAssertEqual(store.load().map(\.words), [[]], "words the user deleted stay deleted")
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.folder.appendingPathComponent("Two.csv").path))
    }

    func testNewWordsLeaveOtherFilesAlone() throws {
        try FileManager.default.createDirectory(at: store.folder, withIntermediateDirectories: true)
        let starters = ["One": "word,meaning\nold,x\nnew,y\n"], file = store.folder.appendingPathComponent("One.csv")
        let old: Set<String> = [TopicStore.key("One", "old")]
        func update(_ data: Data) throws -> (data: Data, given: Set<String>, isDone: Bool) {
            try data.write(to: file)
            let (given, isDone) = store.addNewWords(starters, to: ["One"], givenWords: old)
            return (try Data(contentsOf: file), given, isDone)
        }
        // The user's own topic, which happens to have our name.
        let own = Data("word\nmine\n".utf8)
        var result = try update(own)
        XCTAssertEqual(result.data, own)
        XCTAssertEqual(result.given, old)
        XCTAssertTrue(result.isDone)
        // Not UTF-8, and a quote that was never closed: leave it, and try again another time.
        for broken in ["word\nold\ncafé\n".data(using: .macOSRoman)!, "word\nold\ncafé\n".data(using: .utf16)!, Data("word,meaning\nold,\"x".utf8)] {
            result = try update(broken)
            XCTAssertEqual(result.data, broken)
            XCTAssertEqual(result.given, old)
            XCTAssertFalse(result.isDone)
        }
        // The mark that Excel puts at the start stays.
        let excel = Data([0xEF, 0xBB, 0xBF]) + Data("word,meaning\r\nold,café\r\n".utf8)
        XCTAssertEqual(try update(excel).data, excel + Data("new,y\n".utf8))
    }

    func testLineFileKeepsWhatItCantRead() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = LineFile(root.appendingPathComponent("Seen.txt"))
        XCTAssertEqual(file.read(), [])
        XCTAssertTrue(file.write(["one", "two"]))
        XCTAssertEqual(file.read(), ["one", "two"])
        try "one\ncafé\ntwo\n".data(using: .macOSRoman)!.write(to: file.url)
        XCTAssertEqual(file.read()?.first, "one")
        XCTAssertEqual(file.read()?.last, "two")
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.url.path)
        XCTAssertNil(file.read())
        XCTAssertFalse(file.write(["three"]))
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
                XCTAssertLessThanOrEqual(word.meaning.count, 120, "\(word.term): the meaning is too long")
                XCTAssertFalse(word.meaning.isEmpty, "\(word.term) has no meaning")
                XCTAssertFalse(word.example.isEmpty, "\(word.term) has no example")
                XCTAssertLessThanOrEqual(word.menuBarText.count, 28, "\(word.term): menu bar text is too long")
            }
        }
    }
}
