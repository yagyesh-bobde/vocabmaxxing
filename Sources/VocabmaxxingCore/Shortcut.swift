/// A keyboard shortcut that works in every app.
public struct Shortcut: Equatable {
    /// The numbers macOS uses for keyboard shortcuts.
    public struct Modifiers: OptionSet, Hashable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }

        public static let command = Modifiers(rawValue: 256)
        public static let shift = Modifiers(rawValue: 512)
        public static let option = Modifiers(rawValue: 2048)
        public static let control = Modifiers(rawValue: 4096)
        /// macOS adds this to its own shortcuts on the F and arrow keys.
        public static let function = Modifiers(rawValue: 131_072)
    }

    public static let space: UInt32 = 49
    /// F1 to F20, in order.
    public static let functionKeys: [UInt32] = [122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90]
    /// Control, Option and W.
    public static let standard = Shortcut(key: 13, modifiers: [.control, .option])

    /// The place of the key on the keyboard, so it stays the same key in every keyboard language.
    public let key: UInt32
    public let modifiers: Modifiers

    public init(key: UInt32, modifiers: Modifiers) {
        self.key = key
        self.modifiers = modifiers
    }

    public init?(saved: String) {
        let numbers = saved.split(separator: " ").compactMap { UInt32($0) }
        guard numbers.count == 2 else { return nil }
        self.init(key: numbers[0], modifiers: Modifiers(rawValue: numbers[1]))
    }

    public var saved: String { "\(key) \(modifiers.rawValue)" }

    /// False for keys people need while they type, such as W or ⌘C.
    public var isSafe: Bool {
        if Self.functionKeys.contains(key) { return true }
        let strong = [Modifiers.control, .option, .command].filter(modifiers.contains).count
        return key == Self.space ? strong > 0 : strong > 1 || strong == 1 && modifiers.contains(.shift)
    }

    /// Whether one of macOS's own shortcuts uses the same keys.
    public func isSame(asSystem key: UInt32, modifiers: UInt32) -> Bool {
        key == self.key && Modifiers(rawValue: modifiers).subtracting(.function) == self.modifiers
            && (!Modifiers(rawValue: modifiers).contains(.function) || Self.functionKeys.contains(key) || (123...126).contains(key))
    }
}

extension Shortcut.Modifiers {
    /// In the order macOS shows them.
    public var symbols: [String] {
        [(Self.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")].filter { contains($0.0) }.map(\.1)
    }
}
