import AppKit
import VocabmaxxingCore

/// Something the user works with in the island, with the keyboard.
protocol IslandContent: NSView {
    var onResize: (() -> Void)? { get set }
    var onDone: (() -> Void)? { get set }
    var firstKeyView: NSView { get }
}

final class IslandView: NSView {
    var onHover: ((Bool) -> Void)?
    var onClick: (() -> Void)?

    private let shape = CAShapeLayer()
    private let clip = CAShapeLayer()
    private let content = NSView()
    private var rows: [NSView] = []
    private let layout: [(view: NSView, gap: CGFloat)]
    private let top: CGFloat
    private let inset: CGFloat
    private var opened: IslandShape
    private let closed: IslandShape
    private let calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

    private static let margin: CGFloat = 40 // room for the shadow and the overshoot
    private static let bottom: CGFloat = 18

    var currentShape: CGPath? { shape.presentation()?.path ?? shape.path }

    /// A word with its topic, meaning, picture and example.
    convenience init(word: Word, topic: String, picture: Extras.Picture?, seen: SeenButton, screen: NSScreen) {
        let term = Self.label(word.term, Design.Font.headword, Design.Color.text, lines: 2)
        let meaning = Self.label(word.meaning, Design.Font.body, Design.Color.text.withAlphaComponent(0.86), lines: 5)
        let natural = max(term.intrinsicContentSize.width, meaning.intrinsicContentSize.width,
                          (word.example as NSString).size(withAttributes: [.font: Design.Font.small]).width + 60)
        let width = picture != nil ? 372 : ceil(min(max(natural, 300), 372))
        func height(_ label: NSTextField) -> CGFloat {
            ceil(label.sizeThatFits(NSSize(width: width, height: .greatestFiniteMagnitude)).height)
        }

        term.attributedStringValue = NSAttributedString(string: word.term, attributes: [
            .font: Design.Font.headword, .foregroundColor: Design.Color.text, .kern: Design.headwordTracking,
        ])

        // Each row with the gap above it. Meaning and example are optional.
        let tag = TagView(topic, maxWidth: width - seen.frame.width - 8)
        let head = NSView(frame: NSRect(x: 0, y: 0, width: width, height: tag.frame.height))
        seen.setFrameOrigin(NSPoint(x: width - seen.frame.width, y: 0))
        head.addSubview(tag)
        head.addSubview(seen)
        term.frame.size = NSSize(width: width + 2, height: height(term))
        meaning.frame.size = NSSize(width: width + 2, height: height(meaning))
        var layout: [(view: NSView, gap: CGFloat)] = [(head, 0), (term, 8)]
        if !word.meaning.isEmpty { layout.append((meaning, 3)) }
        if let picture { layout.append((PictureView(picture, term: word.term, width: width), 12)) }
        if !word.example.isEmpty { layout.append((ExampleBox(word.example, width: width), picture == nil ? 14 : 10)) }
        self.init(layout, width: width, inset: 18, screen: screen)
        let body = NSRect(x: Self.margin, y: Self.margin, width: opened.width, height: opened.height)
        addTrackingArea(NSTrackingArea(rect: body, options: [.mouseEnteredAndExited, .activeAlways], owner: self))
    }

    /// Something to work with. `room` is the most height it can grow to.
    convenience init(_ view: IslandContent, room: CGFloat, screen: NSScreen) {
        self.init([(view, 0)], width: view.frame.width, inset: 10, room: room, screen: screen)
        view.onResize = { [weak self] in self?.fit() }
    }

    /// Each view with the gap above it, from top to bottom.
    private init(_ layout: [(view: NSView, gap: CGFloat)], width: CGFloat, inset: CGFloat, room: CGFloat = 0, screen: NSScreen) {
        self.layout = layout
        self.inset = inset
        let contentHeight = layout.reduce(0) { $0 + $1.gap + $1.view.frame.height }

        // Text starts below the camera on a notched screen.
        let notch = screen.safeAreaInsets.top
        top = notch > 0 ? notch + 8 : 16
        let total = top + contentHeight + Self.bottom
        opened = IslandShape(width: width + inset * 2, height: total, shoulder: 14, corner: Design.Radius.island)
        if notch > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            closed = IslandShape(width: screen.frame.width - left.width - right.width, height: notch, shoulder: 0, corner: 10)
        } else {
            closed = IslandShape(width: 160, height: 0, shoulder: 0, corner: 0)
        }

        super.init(frame: NSRect(x: 0, y: 0, width: opened.width + Self.margin * 2, height: max(total, room) + Self.margin))
        appearance = Design.islandAppearance
        wantsLayer = true
        shape.frame = bounds
        shape.fillColor = .black
        shape.lineWidth = 1
        shape.shadowColor = .black
        shape.shadowRadius = 14
        shape.shadowOffset = CGSize(width: 0, height: -6)
        layer?.addSublayer(shape)

        content.frame = bounds
        content.wantsLayer = true
        addSubview(content)
        clip.frame = bounds
        content.layer?.mask = clip

        rows = layout.map(\.view)
        for row in rows {
            row.wantsLayer = true
            content.addSubview(row)
        }
        place()
    }

    /// Puts the rows under each other and returns the height of the island around them.
    @discardableResult
    private func place() -> CGFloat {
        var y = bounds.height - top
        for (view, gap) in layout {
            y -= gap + view.frame.height
            // Labels pad their text by 2pt, so they start 2pt earlier to line up.
            view.setFrameOrigin(NSPoint(x: Self.margin + inset - (view is NSTextField ? 2 : 0), y: y))
        }
        return bounds.height - y + Self.bottom
    }

    /// Grows or shrinks to the new height of the content.
    private func fit() {
        let from = currentShape
        opened.height = min(place(), bounds.height - Self.margin)
        let target = opened.path(in: bounds)
        morph(from: calm ? target : from ?? target, to: opened, response: 0.25, damping: 1, glow: true, fresh: false)
    }

    required init?(coder: NSCoder) { nil }

    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }
    override func mouseDown(with event: NSEvent) { onClick?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: Motion

    func open(from current: CGPath?) {
        let start = current ?? closed.path(in: bounds)
        morph(from: calm ? opened.path(in: bounds) : start, to: opened, response: 0.42, damping: 0.8, glow: true, fresh: current == nil)
        for (index, row) in rows.enumerated() {
            let delay = calm ? 0 : 0.10 + Double(index) * 0.04
            fade(row, from: 0, to: 1, rise: calm ? 0 : 8, duration: 0.28, delay: delay)
        }
        if calm { fadeWhole(from: 0, to: 1) }
    }

    func close(done: @escaping () -> Void) {
        CATransaction.begin()
        CATransaction.setCompletionBlock(done)
        if calm {
            fadeWhole(from: 1, to: 0)
        } else {
            rows.forEach { fade($0, from: $0.layer?.presentation()?.opacity ?? 1, to: 0, rise: 0, duration: 0.14, delay: 0) }
            morph(from: currentShape ?? opened.path(in: bounds), to: closed, response: 0.4, damping: 1, glow: false, fresh: false)
        }
        CATransaction.commit()
    }

    private func morph(from: CGPath, to: IslandShape, response: Double, damping: Double, glow: Bool, fresh: Bool) {
        let target = to.path(in: bounds)
        let spring = CASpringAnimation(keyPath: "path")
        spring.mass = 1
        spring.stiffness = pow(2 * .pi / response, 2)
        spring.damping = 4 * .pi * damping / response
        spring.duration = min(spring.settlingDuration, 0.9)
        spring.fromValue = from
        spring.toValue = target

        // A faint edge and shadow keep the shape visible on dark windows. Both vanish when it is closed.
        let edge = CABasicAnimation(keyPath: "strokeColor")
        let shadow = CABasicAnimation(keyPath: "shadowOpacity")
        let edgeColor = NSColor(white: 1, alpha: glow ? 0.16 : 0).cgColor
        edge.fromValue = fresh ? NSColor(white: 1, alpha: 0).cgColor : shape.presentation()?.strokeColor ?? edgeColor
        edge.toValue = edgeColor
        shadow.fromValue = fresh ? 0 : shape.presentation()?.shadowOpacity ?? 0.4
        shadow.toValue = glow ? 0.4 : 0
        edge.duration = 0.25
        shadow.duration = 0.25

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shape.path = target
        clip.path = target
        shape.strokeColor = edgeColor
        shape.shadowOpacity = glow ? 0.4 : 0
        CATransaction.commit()
        shape.add(spring, forKey: "path")
        clip.add(spring, forKey: "path")
        shape.add(edge, forKey: "edge")
        shape.add(shadow, forKey: "shadow")
    }

    private func fade(_ row: NSView, from: Float, to: Float, rise: CGFloat, duration: Double, delay: Double) {
        row.alphaValue = CGFloat(to)
        let opacity = CABasicAnimation(keyPath: "opacity")
        opacity.fromValue = from
        opacity.toValue = to
        let slide = CABasicAnimation(keyPath: "transform.translation.y")
        slide.fromValue = rise
        slide.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [opacity, slide]
        group.duration = duration
        group.beginTime = CACurrentMediaTime() + delay
        group.fillMode = .backwards
        group.timingFunction = Design.easeOut
        row.layer?.add(group, forKey: "fade")
    }

    private func fadeWhole(from: Float, to: Float) {
        alphaValue = CGFloat(to)
        let opacity = CABasicAnimation(keyPath: "opacity")
        opacity.fromValue = from
        opacity.toValue = to
        opacity.duration = 0.2
        layer?.add(opacity, forKey: "fade")
    }

    // MARK: Text

    static func label(_ text: String, _ font: NSFont, _ color: NSColor, lines: Int) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = font
        label.textColor = color
        label.isSelectable = false
        label.maximumNumberOfLines = lines
        label.cell?.truncatesLastVisibleLine = true
        return label
    }
}
