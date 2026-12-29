import AppKit
import Carbon
import VocabmaxxingCore

/// A shortcut that works while any app is in front. It needs no permission from the user.
final class Hotkey {
    var onPress: (() -> Void)?
    private var registered: EventHotKeyRef?

    init() {
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, me in
            guard let me else { return noErr }
            Unmanaged<Hotkey>.fromOpaque(me).takeUnretainedValue().onPress?()
            return noErr
        }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    /// Replaces the shortcut. nil switches it off. Returns false when macOS refuses it.
    @discardableResult
    func use(_ shortcut: Shortcut?) -> Bool {
        if let registered { UnregisterEventHotKey(registered) }
        registered = nil
        guard let shortcut else { return true }
        let id = EventHotKeyID(signature: 0x766F_6361, id: 1)
        return RegisterEventHotKey(shortcut.key, shortcut.modifiers.rawValue, id, GetApplicationEventTarget(), 0, &registered) == noErr
    }

    /// Only knows macOS's own shortcuts. There is no way to ask what other apps use.
    static func isTaken(_ shortcut: Shortcut) -> Bool {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr, let keys = list?.takeRetainedValue() as? [[String: Any]] else { return false }
        return keys.contains {
            guard $0[kHISymbolicHotKeyEnabled as String] as? Bool == true,
                  let key = $0[kHISymbolicHotKeyCode as String] as? UInt32,
                  let modifiers = $0[kHISymbolicHotKeyModifiers as String] as? UInt32 else { return false }
            return shortcut.isSame(asSystem: key, modifiers: modifiers)
        }
    }
}

extension Shortcut {
    init(_ event: NSEvent) {
        self.init(key: UInt32(event.keyCode), modifiers: Modifiers(event.modifierFlags))
    }

    var parts: [String] { modifiers.symbols + [keyName] }

    /// What is printed on the key, in the keyboard language used now.
    var keyName: String {
        if let number = Self.functionKeys.firstIndex(of: key) { return "F\(number + 1)" }
        let names: [UInt32: String] = [Self.space: "Space", 36: "↩", 48: "⇥", 51: "⌫", 117: "⌦", 123: "←", 124: "→", 125: "↓", 126: "↑"]
        if let name = names[key] { return name }
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return "?" }
        let layout = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        var dead: UInt32 = 0, count = 0, letters = [UniChar](repeating: 0, count: 4)
        layout.withUnsafeBytes {
            _ = UCKeyTranslate($0.bindMemory(to: UCKeyboardLayout.self).baseAddress, UInt16(key), UInt16(kUCKeyActionDisplay), 0,
                               UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, 4, &count, &letters)
        }
        let name = String(utf16CodeUnits: letters, count: count).uppercased()
        return name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "?" : name
    }

    /// Shows the shortcut next to a menu item.
    func show(on item: NSMenuItem) {
        if let number = Self.functionKeys.firstIndex(of: key), let scalar = UnicodeScalar(NSF1FunctionKey + number) {
            item.keyEquivalent = String(scalar)
        } else {
            item.keyEquivalent = key == Self.space ? " " : keyName.lowercased()
        }
        var flags: NSEvent.ModifierFlags = []
        if modifiers.contains(.control) { flags.insert(.control) }
        if modifiers.contains(.option) { flags.insert(.option) }
        if modifiers.contains(.shift) { flags.insert(.shift) }
        if modifiers.contains(.command) { flags.insert(.command) }
        item.keyEquivalentModifierMask = flags
    }
}

extension Shortcut.Modifiers {
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.control) { insert(.control) }
        if flags.contains(.option) { insert(.option) }
        if flags.contains(.shift) { insert(.shift) }
        if flags.contains(.command) { insert(.command) }
    }
}
