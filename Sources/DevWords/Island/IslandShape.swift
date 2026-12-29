import CoreGraphics

struct IslandShape {
    var width, height, shoulder, corner: CGFloat

    /// Hangs from the top centre of `bounds`. Always the same path elements, so any two shapes can morph.
    func path(in bounds: CGRect) -> CGPath {
        let top = bounds.maxY + 2 // the top line sits off screen
        let edge = bounds.maxY, bottom = bounds.maxY - height
        let left = bounds.midX - width / 2, right = bounds.midX + width / 2
        let path = CGMutablePath()
        path.move(to: CGPoint(x: left - shoulder, y: top))
        path.addLine(to: CGPoint(x: left - shoulder, y: edge))
        path.addQuadCurve(to: CGPoint(x: left, y: edge - shoulder), control: CGPoint(x: left, y: edge))
        path.addLine(to: CGPoint(x: left, y: bottom + corner))
        path.addQuadCurve(to: CGPoint(x: left + corner, y: bottom), control: CGPoint(x: left, y: bottom))
        path.addLine(to: CGPoint(x: right - corner, y: bottom))
        path.addQuadCurve(to: CGPoint(x: right, y: bottom + corner), control: CGPoint(x: right, y: bottom))
        path.addLine(to: CGPoint(x: right, y: edge - shoulder))
        path.addQuadCurve(to: CGPoint(x: right + shoulder, y: edge), control: CGPoint(x: right, y: edge))
        path.addLine(to: CGPoint(x: right + shoulder, y: top))
        path.closeSubpath()
        return path
    }
}
