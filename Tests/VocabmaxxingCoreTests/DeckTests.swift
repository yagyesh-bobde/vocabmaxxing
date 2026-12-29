import XCTest
@testable import VocabmaxxingCore

final class DeckTests: XCTestCase {
    private func cards(_ count: Int, important: Int = 0, prefix: String = "w") -> [Deck.Card] {
        (0..<count).map { Deck.Card(id: "\(prefix)\($0)", important: $0 < important) }
    }

    func testEveryWordAppearsAndImportantOnesRepeat() {
        for important in [0, 1, 8, 9, 40, 100] {
            let all = cards(100, important: important)
            let counts = Dictionary(Deck.deal(all, after: nil).map { ($0, 1) }, uniquingKeysWith: +)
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
}
