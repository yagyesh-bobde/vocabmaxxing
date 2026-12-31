import XCTest
@testable import VocabmaxxingCore

final class DeckTests: XCTestCase {
    private func cards(_ count: Int, important: Int = 0, prefix: String = "w") -> [Deck.Card] {
        (0..<count).map { Deck.Card(id: "\(prefix)\($0)", important: $0 < important) }
    }

    func testEveryWordAppearsAndImportantOnesRepeat() {
        for important in [0, 1, 8, 9, 40, 100] {
            let all = cards(100, important: important)
            let counts = Dictionary(Deck.deal(all, after: []).map { ($0, 1) }, uniquingKeysWith: +)
            for card in all { XCTAssertEqual(counts[card.id], card.important ? Deck.repeats : 1) }
        }
    }

    func testNeverShowsTheSameWordTwiceInARow() {
        for count in [2, 3, 5, 60] {
            let all = cards(count, important: count / 2)
            var deck = Deck()
            deck.sync(all)
            for _ in 0..<2_000 {
                let last = deck.current
                deck.advance(all)
                XCTAssertNotEqual(deck.current, last)
            }
            XCTAssertLessThan(deck.order.count, 1_000)
        }
    }

    /// 68 of 185 words marked Repeat used to bring the same word back after 2 to 24 others.
    func testAWordRestsBeforeItComesBack() {
        for (count, important) in [(185, 68), (185, 0), (185, 185), (100, 1), (20, 5), (600, 200)] {
            let all = cards(count, important: important)
            let round = important == 0 ? count : important + (count - important) / 2
            var deck = Deck()
            deck.sync(all)
            var lastShown: [String: Int] = [:]
            for turn in 0..<3_000 {
                let word = deck.current!
                if let before = lastShown[word] {
                    XCTAssertGreaterThan(turn - before, round / 2, "\(count) words, \(important) marked")
                }
                lastShown[word] = turn
                deck.advance(all)
            }
            XCTAssertEqual(lastShown.count, count)
        }
    }

    func testForgettingWhatIsNextShowsUnseenWordsFirst() {
        let all = cards(50, important: 20)
        var deck = Deck()
        deck.sync(all)
        for _ in 0..<20 { deck.advance(all) }
        let current = deck.current
        deck.forgetUpcoming()
        let seen = Set(deck.order)
        deck.sync(all)
        XCTAssertEqual(deck.current, current)
        for _ in 0..<(50 - seen.count) {
            deck.advance(all)
            XCTAssertFalse(seen.contains(deck.current!))
        }
    }

    func testOneWordAndNoWords() {
        var deck = Deck()
        deck.sync([])
        deck.advance([])
        XCTAssertNil(deck.current)
        let one = cards(1, important: 1)
        deck.sync(one)
        XCTAssertEqual(deck.current, "w0")
        deck.advance(one)
        XCTAssertEqual(deck.current, "w0")
        deck.sync([])
        XCTAssertNil(deck.current)
    }

    func testBackReturnsToThePreviousWordAcrossDecks() {
        let all = cards(3)
        var deck = Deck()
        deck.sync(all)
        for _ in 0..<10 {
            let before = deck.current
            deck.advance(all)
            var copy = deck
            copy.back()
            XCTAssertEqual(copy.current, before)
        }
    }

    func testSyncKeepsCurrentWordAndAddsNewOnesLater() {
        let all = cards(20)
        var deck = Deck()
        deck.sync(all)
        for _ in 0..<5 { deck.advance(all) }
        let current = deck.current
        deck.sync(all + cards(10, prefix: "new"))
        XCTAssertEqual(deck.current, current)
        let upcoming = Set(deck.order.dropFirst(deck.position + 1))
        for index in 0..<10 { XCTAssertTrue(upcoming.contains("new\(index)")) }
    }

    func testSyncDropsRemovedWords() {
        var deck = Deck()
        deck.sync(cards(20))
        let rest = cards(20).filter { $0.id != deck.current }
        deck.sync(rest)
        XCTAssertNotNil(deck.current)
        XCTAssertEqual(Set(deck.order), Set(rest.map(\.id)))
    }

    func testBadSavedPositionIsIgnored() {
        XCTAssertEqual(Deck(order: ["a"], position: 9).position, 0)
    }

    func testAWordMarkedAsSeenDoesNotComeBack() {
        let all = cards(40, important: 10)
        var deck = Deck()
        deck.sync(all)
        for _ in 0..<5 { deck.advance(all) }
        let seen = deck.current!, left = all.filter { $0.id != seen }
        deck.sync(left, resting: [seen])
        XCTAssertEqual(deck.current, seen, "it stays until the next word")
        for _ in 0..<500 {
            deck.advance(left)
            XCTAssertNotEqual(deck.current, seen)
        }
    }

    func testYouCanGoBackToAWordMarkedAsSeen() {
        let all = cards(40)
        var deck = Deck()
        deck.sync(all)
        let seen = deck.current!, left = all.filter { $0.id != seen }
        deck.advance(all)
        deck.sync(left, resting: [seen])
        deck.back()
        XCTAssertEqual(deck.current, seen)
    }

    func testOneInThreeWordsHasAPictureWhileThereAreAny() {
        let all = (0..<900).map { Deck.Card(id: "w\($0)", important: false, pictured: $0 < 100) }
        var deck = Deck()
        deck.sync(all)
        let start = deck.order.prefix(300)
        XCTAssertEqual(start.filter { Int($0.dropFirst())! < 100 }.count, 100)
        XCTAssertEqual(Set(deck.order).count, 900)
    }

    func testThousandsOfNewWordsAreQuick() {
        let few = cards(230, important: 70)
        var deck = Deck()
        deck.sync(few)
        let current = deck.current, all = few + cards(25_000, important: 2_500, prefix: "new")
        let start = Date()
        deck.sync(all)
        deck.advance(all)
        XCTAssertLessThan(Date().timeIntervalSince(start), 2)
        XCTAssertEqual(deck.order.first, current)
        XCTAssertEqual(Set(deck.order).count, all.count)
    }
}
