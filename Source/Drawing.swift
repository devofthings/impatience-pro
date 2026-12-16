import AppKit

let ink = 0x151633
let mint = 0x57ffe1
let gold = 0xffc239
let ivory = 0xfffcf4

func color(_ hex: Int, _ alpha: Double = 1) -> NSColor {
    NSColor(
        srgbRed: Double(hex >> 16 & 255) / 255,
        green: Double(hex >> 8 & 255) / 255,
        blue: Double(hex & 255) / 255, alpha: alpha)
}

func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }

struct Pen {
    let c: CGContext

    func layer(
        _ x: Double = 0, _ y: Double = 0, rotation: Double = 0,
        sx: Double = 1, sy: Double = 1, alpha: Double = 1, bounds: CGRect? = nil, _ draw: () -> Void
    ) {
        guard alpha > 0 else { return }
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.rotate(by: rotation)
        c.scaleBy(x: sx, y: sy)
        if alpha < 1 {
            c.setAlpha(unit(alpha))
            if let bounds {
                c.beginTransparencyLayer(in: bounds, auxiliaryInfo: nil)
            } else {
                c.beginTransparencyLayer(auxiliaryInfo: nil)
            }
        }
        draw()
        if alpha < 1 { c.endTransparencyLayer() }
        c.restoreGState()
    }

    func shape(
        _ path: CGPath, _ fill: Int, _ width: Double = 0, _ border: Int = ink,
        bottom: Int? = nil, alpha: Double = 1
    ) {
        c.saveGState()
        c.setAlpha(alpha)
        c.setLineJoin(.round)
        if let end = bottom,
            let gradient = CGGradient(
                colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                colors: [color(fill).cgColor, color(end).cgColor] as CFArray, locations: nil)
        {
            let b = path.boundingBoxOfPath
            c.saveGState()
            c.addPath(path)
            c.clip()
            c.drawLinearGradient(gradient, start: p(b.midX, b.minY), end: p(b.midX, b.maxY), options: [])
            c.restoreGState()
        } else {
            c.addPath(path)
            c.setFillColor(color(fill).cgColor)
            c.fillPath()
        }
        if width > 0 { line(path, border, width) }
        c.restoreGState()
    }

    func box(
        _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double,
        _ fill: Int, _ width: Double = 0, _ border: Int = ink, bottom: Int? = nil
    ) {
        shape(
            CGPath(
                roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r,
                cornerHeight: r, transform: nil), fill, width, border, bottom: bottom)
    }

    func oval(
        _ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ fill: Int,
        _ width: Double = 0, _ border: Int = ink, alpha: Double = 1
    ) {
        let rect = CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)
        shape(CGPath(ellipseIn: rect, transform: nil), fill, width, border, alpha: alpha)
    }

    func path(_ points: [CGPoint], closed: Bool = false) -> CGPath {
        let line = CGMutablePath()
        line.addLines(between: points)
        if closed { line.closeSubpath() }
        return line
    }

    func line(_ path: CGPath, _ hex: Int, _ width: Double) {
        c.saveGState()
        c.setLineCap(.round)
        c.setLineJoin(.round)
        c.setStrokeColor(color(hex).cgColor)
        c.setLineWidth(width)
        c.addPath(path)
        c.strokePath()
        c.restoreGState()
    }

    func line(_ points: [CGPoint], _ hex: Int, _ width: Double) {
        line(path(points), hex, width)
    }

    func bolt(_ x: Double, _ y: Double, _ size: Double, turn: Double = 0) {
        layer(x, y, rotation: turn, sx: size, sy: size) {
            let edge = path(
                [
                    p(0, -11), p(7, -11), p(2, -2), p(9, -2), p(-4, 12),
                    p(-1, 3), p(-8, 3),
                ], closed: true)
            shape(edge, 0xffed63, 2.7, bottom: 0xff862b)
            line([p(1, -8.5), p(-3.2, 0)], 0xfffce4, 1.65)
        }
    }

    func star(_ x: Double, _ y: Double, _ radius: Double, _ fill: Int, turn: Double = 0) {
        guard radius > 0.1 else { return }
        layer(x, y, rotation: turn, sx: radius, sy: radius) {
            let s = CGMutablePath()
            s.move(to: p(0, -1.2))
            s.addQuadCurve(to: p(1, 0), control: p(0.13, -0.13))
            s.addQuadCurve(to: p(0, 1.2), control: p(0.13, 0.13))
            s.addQuadCurve(to: p(-1, 0), control: p(-0.13, 0.13))
            s.addQuadCurve(to: p(0, -1.2), control: p(-0.13, -0.13))
            s.closeSubpath()
            shape(s, fill, 0.23)
        }
    }

    func label(_ value: String, _ x: Double, _ y: Double, _ size: Double, _ hex: Int) {
        let font = NSFont.systemFont(ofSize: size, weight: .black)
        let rounded =
            font.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? font
        let text = NSAttributedString(
            string: value, attributes: [.font: rounded, .foregroundColor: color(hex)])
        let extent = text.size()
        text.draw(at: p(x - extent.width / 2, y - extent.height / 2))
    }
}
