import XCTest
@testable import VocabmaxxingCore

final class ShortcutTests: XCTestCase {
    func testSavesAndLoads() {
        let shortcut = Shortcut(key: 3, modifiers: [.option, .shift])
        XCTAssertEqual(Shortcut(saved: shortcut.saved), shortcut)
        for broken in ["", "3", "a b", "3 -1", "1 2 3"] { XCTAssertNil(Shortcut(saved: broken), broken) }
    }

    func testRefusesKeysNeededForTyping() {
        XCTAssertTrue(Shortcut.standard.isSafe)
        XCTAssertTrue(Shortcut(key: 3, modifiers: [.option, .shift]).isSafe)
        XCTAssertTrue(Shortcut(key: Shortcut.space, modifiers: .option).isSafe)
        XCTAssertTrue(Shortcut(key: Shortcut.functionKeys[4], modifiers: []).isSafe)
        for modifiers: Shortcut.Modifiers in [[], .shift, .command, .option, .control] {
            XCTAssertFalse(Shortcut(key: 8, modifiers: modifiers).isSafe)
        }
        XCTAssertFalse(Shortcut(key: Shortcut.space, modifiers: .shift).isSafe)
    }

    func testKnowsShortcutsOfTheSystem() {
        let spotlight = Shortcut(key: Shortcut.space, modifiers: .command)
        XCTAssertTrue(spotlight.isSame(asSystem: 49, modifiers: 256))
        XCTAssertFalse(spotlight.isSame(asSystem: 49, modifiers: 256 + 2048))
        XCTAssertFalse(spotlight.isSame(asSystem: 48, modifiers: 256))
        XCTAssertTrue(Shortcut(key: 103, modifiers: []).isSame(asSystem: 103, modifiers: 131_072))
        XCTAssertFalse(Shortcut(key: 3, modifiers: .control).isSame(asSystem: 3, modifiers: 4096 + 131_072))
    }

    func testSymbolsFollowTheOrderOfTheMac() {
        XCTAssertEqual(Shortcut.Modifiers([.command, .shift, .option, .control]).symbols, ["⌃", "⌥", "⇧", "⌘"])
    }
}
