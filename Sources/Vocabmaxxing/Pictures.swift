import AppKit
import VocabmaxxingCore

/// The pictures that come with the app. Big ones are read when they are needed, small ones are kept.
final class Pictures {
    static let shared = Pictures()
    private let small = NSCache<NSString, CGImage>()
    private let queue = DispatchQueue(label: "pictures", qos: .userInitiated)

    private init() { small.countLimit = 150 }

    func big(_ name: String) -> CGImage? { read(name, width: 744) }

    /// Answers on the main thread, right away when the picture was used before.
    func small(_ name: String, done: @escaping (CGImage?) -> Void) {
        if let image = small.object(forKey: name as NSString) { return done(image) }
        queue.async { [weak self] in
            let image = self?.read(name, width: 144)
            DispatchQueue.main.async {
                if let image { self?.small.setObject(image, forKey: name as NSString) }
                done(image)
            }
        }
    }

    private func read(_ name: String, width: Int) -> CGImage? {
        guard !name.isEmpty, let file = Bundle.main.url(forResource: name, withExtension: "avif", subdirectory: "Pictures"),
              let source = CGImageSourceCreateWithURL(file as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: width,
            kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary)
    }
}

/// Before on the left, after on the right. The line between them follows the mouse.
final class PictureView: NSView {
    static let shape: CGFloat = 2 / 3 // height for each point of width
    private let before = CALayer(), after = CALayer(), mask = CALayer(), line = CALayer()
    private let labels: [NSView]
    private let compares: Bool
    private let calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

    init(_ picture: Extras.Picture, term: String, width: CGFloat) {
        let old = Pictures.shared.big(picture.before)
        compares = old != nil
        labels = compares ? [PictureLabel("Before"), PictureLabel("After")] : []
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: (width * Self.shape).rounded()))
        wantsLayer = true
        guard let layer else { return }
        layer.cornerRadius = Design.Radius.box
        layer.cornerCurve = .continuous
        layer.masksToBounds = true
        layer.borderWidth = 1
        layer.borderColor = Design.Color.pictureEdge.cgColor
        for (picture, image) in [(before, old), (after, Pictures.shared.big(picture.after))] {
            picture.frame = bounds
            picture.contents = image
            picture.contentsGravity = .resizeAspectFill
            layer.addSublayer(picture)
        }
        if compares {
            mask.backgroundColor = .black
            mask.anchorPoint = CGPoint(x: 0, y: 0)
            mask.bounds = CGRect(origin: .zero, size: bounds.size)
            after.mask = mask
            line.backgroundColor = .white
            line.frame = CGRect(x: 0, y: 0, width: 2, height: bounds.height)
            line.shadowOpacity = 0.35
            line.shadowRadius = 3
            line.shadowOffset = .zero
            layer.addSublayer(line)
            labels[0].setFrameOrigin(NSPoint(x: 8, y: 8))
            labels[1].setFrameOrigin(NSPoint(x: width - labels[1].frame.width - 8, y: 8))
            labels.forEach(addSubview)
            move(to: 0.5)
            addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect], owner: self))
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
        setAccessibilityLabel(compares ? "\(term), before and after" : term)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil, compares, !calm { sweep() }
    }

    override func mouseMoved(with event: NSEvent) { follow(event) }
    override func mouseEntered(with event: NSEvent) { follow(event) }
    override func mouseExited(with event: NSEvent) { move(to: 0.5, seconds: calm ? 0 : 0.3) }

    private func follow(_ event: NSEvent) {
        move(to: min(max(convert(event.locationInWindow, from: nil).x / bounds.width, 0), 1))
    }

    /// Shows all of the old picture, then wipes to the middle, so the eye catches what changes.
    private func sweep() {
        for part in [mask, line] {
            let slide = CABasicAnimation(keyPath: "position.x")
            slide.fromValue = part.position.x + bounds.width / 2
            slide.toValue = part.position.x
            slide.duration = 0.7
            slide.beginTime = CACurrentMediaTime() + 0.35
            slide.fillMode = .backwards
            slide.timingFunction = Design.easeInOut
            part.add(slide, forKey: "slide")
        }
    }

    private func move(to part: CGFloat, seconds: Double = 0) {
        let x = (bounds.width * part).rounded()
        CATransaction.begin()
        CATransaction.setDisableActions(seconds == 0)
        CATransaction.setAnimationDuration(seconds)
        CATransaction.setAnimationTimingFunction(Design.easeOut)
        [mask, line].forEach { $0.removeAnimation(forKey: "slide") }
        mask.position.x = x
        line.position.x = x
        CATransaction.commit()
        labels[0].alphaValue = x > labels[0].frame.maxX + 4 ? 1 : 0
        labels[1].alphaValue = x < labels[1].frame.minX - 4 ? 1 : 0
    }
}

/// A small dark label that stays readable on any picture.
private final class PictureLabel: NSView {
    init(_ text: String) {
        let label = NSTextField(labelWithString: text)
        label.font = Design.Font.tag
        label.textColor = Design.Color.text
        label.sizeToFit()
        super.init(frame: NSRect(x: 0, y: 0, width: ceil(label.frame.width) + 12, height: 20))
        wantsLayer = true
        layer?.backgroundColor = Design.Color.onPicture.cgColor
        layer?.cornerRadius = 10
        label.setFrameOrigin(NSPoint(x: 6, y: (20 - label.frame.height) / 2))
        addSubview(label)
    }

    required init?(coder: NSCoder) { nil }
}

/// Marks a word as seen, or takes that back.
final class SeenButton: NSButton {
    private let change: (Bool) -> Void
    private var hovering = false { didSet { needsDisplay = true } }
    private(set) var isSeen: Bool { didSet { look() } }

    init(_ isSeen: Bool, change: @escaping (Bool) -> Void) {
        self.isSeen = isSeen
        self.change = change
        super.init(frame: NSRect(x: 0, y: 0, width: 0, height: 20))
        isBordered = false
        font = Design.Font.tag
        setButtonType(.momentaryChange)
        imagePosition = .imageLeading
        imageHugsTitle = true
        target = self
        action = #selector(toggle)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        look()
        // Wide enough for both texts, so nothing moves when it is pressed.
        let here = self.isSeen
        let widths = [true, false].map { seen -> CGFloat in
            self.isSeen = seen
            return ceil(super.intrinsicContentSize.width)
        }
        self.isSeen = here
        look() // changes in an init don't call didSet
        frame.size.width = (widths.max() ?? 0) + 18
    }

    required init?(coder: NSCoder) { nil }

    @objc func toggle() {
        isSeen.toggle()
        change(isSeen)
    }

    private func look() {
        title = isSeen ? "Seen" : "Mark as seen"
        image = NSImage(systemSymbolName: isSeen ? "checkmark" : "eye", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 10, weight: .semibold))
        contentTintColor = isSeen ? Design.Color.text : Design.Color.textSecondary
        toolTip = isSeen ? "Click to show this word again" : "Don't show this word again"
        needsDisplay = true
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        (hovering ? Design.Color.fillHover : Design.Color.fill).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
        super.draw(dirtyRect)
    }
}
