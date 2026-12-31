import AppKit

/// The full word, meaning and example at the top of the menu.
enum MenuHeader {
    private static let width: CGFloat = 280

    static func view(for entry: WordLibrary.Entry?, sawEverything: Bool) -> NSView {
        let gap = NSMutableParagraphStyle()
        gap.paragraphSpacing = 4
        var lines: [NSAttributedString] = []
        func line(_ string: String, _ font: NSFont, _ color: NSColor) {
            guard !string.isEmpty else { return }
            lines.append(NSAttributedString(string: string, attributes: [
                .font: font, .foregroundColor: color, .paragraphStyle: gap,
            ]))
        }

        if let entry {
            line(entry.word.term, Design.Font.title, Design.Color.text)
            line(entry.word.meaning, Design.Font.small, Design.Color.text)
            line(entry.word.example, Design.Font.small, Design.Color.textSecondary)
        } else if sawEverything {
            line("You have seen every word", Design.Font.title, Design.Color.text)
            line("Switch on another topic, or show the seen words again.", Design.Font.small, Design.Color.text)
        } else {
            line("No words to show", Design.Font.title, Design.Color.text)
            line("Switch on a topic, or add words with Edit Words.", Design.Font.small, Design.Color.text)
        }

        let text = NSMutableAttributedString()
        for (index, line) in lines.enumerated() {
            if index > 0 { text.append(NSAttributedString(string: "\n")) }
            text.append(line)
        }
        let label = NSTextField(wrappingLabelWithString: "")
        label.isSelectable = false
        label.attributedStringValue = text
        let height = ceil(label.sizeThatFits(NSSize(width: width, height: .greatestFiniteMagnitude)).height)
        let tag = entry.map { TagView($0.topic, maxWidth: width) }
        let tagSpace = tag.map { $0.frame.height + 6 } ?? 0
        let view = NSView(frame: NSRect(x: 0, y: 0, width: width + 28, height: height + tagSpace + 14))
        label.frame = NSRect(x: 12, y: 6, width: width + 2, height: height)
        view.addSubview(label)
        if let tag {
            tag.setFrameOrigin(NSPoint(x: 14, y: view.frame.height - tag.frame.height - 8))
            view.addSubview(tag)
        }
        return view
    }
}
