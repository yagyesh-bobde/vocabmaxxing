import AppKit
import VocabmaxxingCore

/// The word above a few words of meaning. One line would be too wide to fit beside the notch.
enum StackedLabel {
    /// Wider than this and macOS starts hiding other menu bar icons behind the notch.
    private static let maxWidth: CGFloat = 102
    private static let size: CGFloat = 9.5
    private static let smallest: CGFloat = 8.5

    static func image(for word: Word) -> NSImage {
        let top = fit(word.term, .bold), bottom = fit(word.menuBarText, .medium)
        let width = min(ceil(max(top.size().width, bottom.size().width)), maxWidth)
        let image = NSImage(size: NSSize(width: width, height: 22), flipped: false) { _ in
            top.draw(in: NSRect(x: 0, y: 11, width: width, height: 12))
            bottom.draw(in: NSRect(x: 0, y: 0, width: width, height: 12))
            return true
        }
        image.isTemplate = true // macOS picks black or white to suit the menu bar
        return image
    }

    /// Shrinks long text a little, then cuts it with "…".
    private static func fit(_ text: String, _ weight: NSFont.Weight) -> NSAttributedString {
        let cut = NSMutableParagraphStyle()
        cut.lineBreakMode = .byTruncatingTail
        func string(_ size: CGFloat) -> NSAttributedString {
            NSAttributedString(string: text.replacingOccurrences(of: "\n", with: " "), attributes: [
                .font: NSFont.systemFont(ofSize: size, weight: weight, width: .condensed), .paragraphStyle: cut,
            ])
        }
        let normal = string(size)
        let width = normal.size().width
        return width <= maxWidth ? normal : string(max(size * maxWidth / width, smallest))
    }
}
