import AppKit

/// Every color, size and shape in one place. See docs/DESIGN.md.
enum Design {
    enum Color {
        static let accent = dynamic(light: 0x2563EB, dark: 0x2563EB)
        /// The glossy blue pill: top, middle, bottom, edge and the dark text on it.
        static let gloss = [0xD6E6FF, 0x9EC5FF, 0xD2F1F7].map { dynamic(light: $0, dark: $0) }
        static let glossEdge = dynamic(light: 0x65A8EF, dark: 0x65A8EF)
        static let onGloss = dynamic(light: 0x0D0D0D, dark: 0x0D0D0D)
        static let surface = dynamic(light: 0xFFFFFF, dark: 0x181818)
        static let sidebar = dynamic(light: 0xF9F9F9, dark: 0x131313)
        static let fill = dynamic(light: 0x0D0D0D, dark: 0xFFFFFF, alpha: (0.06, 0.08))
        static let fillHover = dynamic(light: 0x0D0D0D, dark: 0xFFFFFF, alpha: (0.10, 0.13))
        static let hairline = dynamic(light: 0x0D0D0D, dark: 0xFFFFFF, alpha: (0.08, 0.08))
        static let text = dynamic(light: 0x0D0D0D, dark: 0xFFFFFF, alpha: (1, 0.96))
        static let textSecondary = dynamic(light: 0x0D0D0D, dark: 0xFFFFFF, alpha: (0.65, 0.68))

        /// A thin edge around pictures, and the dark label on top of them.
        static let pictureEdge = dynamic(light: 0xFFFFFF, dark: 0xFFFFFF, alpha: (0.12, 0.12))
        static let onPicture = dynamic(light: 0x000000, dark: 0x000000, alpha: (0.6, 0.6))

        /// Something went wrong. Only used on the black island.
        static let warning = dynamic(light: 0xFFB4A8, dark: 0xFFB4A8)

        private static func dynamic(light: Int, dark: Int, alpha: (CGFloat, CGFloat) = (1, 1)) -> NSColor {
            NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                let hex = isDark ? dark : light
                return NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                               blue: CGFloat(hex & 0xFF) / 255, alpha: isDark ? alpha.1 : alpha.0)
            }
        }
    }

    enum Font {
        static let headword = NSFont.systemFont(ofSize: 24, weight: .medium)
        static let title = NSFont.systemFont(ofSize: 16, weight: .medium)
        static let input = NSFont.systemFont(ofSize: 16)
        static let body = NSFont.systemFont(ofSize: 14)
        static let bodyStrong = NSFont.systemFont(ofSize: 14, weight: .medium)
        static let small = NSFont.systemFont(ofSize: 13)
        static let button = NSFont.systemFont(ofSize: 13, weight: .medium)
        static let tag = NSFont.systemFont(ofSize: 11, weight: .medium)
    }

    static let easeOut = CAMediaTimingFunction(controlPoints: 0.23, 1, 0.32, 1)
    static let easeInOut = CAMediaTimingFunction(controlPoints: 0.77, 0, 0.175, 1)

    enum Radius {
        static let thumbnail: CGFloat = 6
        static let row: CGFloat = 8
        static let box: CGFloat = 14
        static let island: CGFloat = 28
    }

    /// Slightly tight letters for the big word.
    static let headwordTracking: CGFloat = -0.6

    /// The one rich detail in the app. Used for the topic tag and the main button.
    static func drawGloss(in rect: NSRect, brightness: CGFloat = 0) {
        let edge = rect.insetBy(dx: 0.5, dy: 0.5)
        let pill = NSBezierPath(roundedRect: edge, xRadius: edge.height / 2, yRadius: edge.height / 2)
        func lit(_ color: NSColor) -> NSColor { color.blended(withFraction: brightness, of: .white) ?? color }
        NSGradient(colors: Color.gloss.map(lit), atLocations: [0, 0.42, 1], colorSpace: .sRGB)?
            .draw(in: pill, angle: NSGraphicsContext.current?.isFlipped == true ? 90 : -90)
        Color.glossEdge.setStroke()
        pill.stroke()
    }

    /// The island is always black, to match the notch, so its colors ignore light mode.
    static let islandAppearance = NSAppearance(named: .darkAqua)
}

/// A capsule button. Primary is glossy blue, secondary is a quiet grey fill.
final class PillButton: NSButton {
    private let primary: Bool
    private var hovering = false { didSet { needsDisplay = true } }

    init(_ title: String, primary: Bool = false, target: AnyObject? = nil, action: Selector? = nil) {
        self.primary = primary
        super.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        isBordered = false
        font = Design.Font.button
        contentTintColor = primary ? Design.Color.onGloss : Design.Color.text
        setButtonType(.momentaryChange)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
    }

    required init?(coder: NSCoder) { nil }

    override var intrinsicContentSize: NSSize {
        NSSize(width: ceil(super.intrinsicContentSize.width) + 24, height: 28)
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override func draw(_ dirtyRect: NSRect) {
        let pressed = isHighlighted
        let shape = pressed ? bounds.insetBy(dx: bounds.width * 0.015, dy: bounds.height * 0.03) : bounds
        if primary, isEnabled {
            Design.drawGloss(in: shape, brightness: hovering ? 0.25 : 0)
        } else {
            (hovering && isEnabled ? Design.Color.fillHover : Design.Color.fill).setFill()
            NSBezierPath(roundedRect: shape, xRadius: shape.height / 2, yRadius: shape.height / 2).fill()
        }
        super.draw(dirtyRect)
    }

    override var focusRingMaskBounds: NSRect { bounds }
    override func drawFocusRingMask() {
        NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
    }
}

/// A small blue capsule with the topic name.
final class TagView: NSView {
    private let label: NSTextField

    init(_ text: String, maxWidth: CGFloat) {
        label = NSTextField(labelWithString: text)
        label.font = Design.Font.tag
        label.textColor = Design.Color.onGloss
        label.lineBreakMode = .byTruncatingTail
        let size = label.intrinsicContentSize
        let width = min(ceil(size.width) + 4, maxWidth - 16)
        super.init(frame: NSRect(x: 0, y: 0, width: width + 16, height: 20))
        label.frame = NSRect(x: 8, y: (20 - size.height) / 2, width: width, height: size.height)
        addSubview(label)
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        Design.drawGloss(in: bounds)
    }
}

/// Quiet selection and a hairline under each row.
final class QuietRowView: NSTableRowView {
    var showsLine = true

    override var isEmphasized: Bool { get { false } set {} }
    override func drawSelection(in dirtyRect: NSRect) {
        Design.Color.fill.setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: showsLine ? 4 : 8, dy: 1), xRadius: Design.Radius.row, yRadius: Design.Radius.row).fill()
    }
    override func drawBackground(in dirtyRect: NSRect) {
        guard showsLine else { return }
        Design.Color.hairline.setFill()
        NSRect(x: 0, y: bounds.maxY - 1, width: bounds.width, height: 1).fill(using: .sourceOver)
    }
}

/// A plain colored background that follows light and dark mode.
final class SurfaceView: NSView {
    private let color: NSColor
    init(_ color: NSColor) {
        self.color = color
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ dirtyRect: NSRect) {
        color.setFill()
        bounds.fill(using: .sourceOver) // dirtyRect can be bigger than the view
    }
}

/// Column titles that line up with the text in the cells below.
final class InsetHeaderCell: NSTableHeaderCell {
    override func drawInterior(withFrame cellFrame: NSRect, in controlView: NSView) {
        super.drawInterior(withFrame: cellFrame.insetBy(dx: 9, dy: 0), in: controlView)
    }
}
