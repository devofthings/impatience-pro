import AppKit

private let candy = [0xff5078, 0xffc72b, 0x37edc4, 0x70b6ff, 0xce86ff, 0xff8144]
private let particleBounds = CGRect(x: -12, y: -12, width: 24, height: 24)

extension Pen {
    func message(_ f: Pose) {
        let letters = Array(f.cheer.title)
        let n = Double(letters.count)
        let size = min(53.0, 360 / n)
        let font = NSFont.systemFont(ofSize: size, weight: .black)
        let display =
            font.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? font
        let widths = letters.map { String($0).size(withAttributes: [.font: display]).width + 1 }
        let total = widths.reduce(0, +)
        var left = -total / 2
        let fade = 1 - ease((f.age - 1.38) / 0.26)
        layer(180, 51, sx: min(1, 318 / total), alpha: fade) {
            for (i, character) in letters.enumerated() {
                let x = left + widths[i] / 2
                left += widths[i]
                if character == " " { continue }
                let t = f.age - Double(i) * 0.026
                guard t > 0 || f.reduced else { continue }
                let bounce = f.reduced ? 1 : ease(t / 0.16) + 0.23 * sin(21 * t) * exp(-4 * t)
                let wobble = f.reduced ? 0 : sin(t * 11) * 2.8
                let y = 16 * pow(x * 2 / total, 2) + wobble + 15 * (1 - bounce)
                let hue = candy[(i + 2 * f.cheer.rawValue) % candy.count]
                let glyph = String(character)
                layer(x, y, rotation: 0.31 * x / total, sx: bounce, sy: bounce) {
                    let origin = p((1 - widths[i]) / 2, -size * 0.62)
                    func draw(_ hex: Int, stroke: Int, width: Double, dy: Double) {
                        let attributes: [NSAttributedString.Key: Any] = [
                            .font: display, .foregroundColor: color(hex),
                            .strokeColor: color(stroke), .strokeWidth: -width,
                        ]
                        glyph.draw(at: p(origin.x, origin.y + dy), withAttributes: attributes)
                    }
                    draw(ink, stroke: ivory, width: 22, dy: 3.5)
                    draw(ink, stroke: ink, width: 14, dy: 3.5)
                    draw(ink, stroke: ink, width: 12, dy: 0)
                    draw(hue, stroke: hue, width: 0, dy: 0)
                }
            }
        }
    }

    func confetti(_ f: Pose) {
        for i in 0..<38 {
            let a = Double(i)
            let sign = i.isMultiple(of: 2) ? -1.0 : 1.0
            let t = f.age - Double(i % 6) * 0.033
            guard t >= 0 && t < 1.14 else { continue }
            let speed = 62 + 63 * (0.5 + 0.5 * sin(a * 31))
            let vy = 190 + 172 * (0.5 + 0.5 * cos(a * 13))
            let x = 180 + sign * (34 + t * speed) + 8 * sin(10 * t + a)
            let y = 165 - t * vy + 297 * t * t
            let bright = candy[(i + f.cheer.rawValue) % candy.count]
            let fade = (1 - ease((t - 0.71) / 0.37)) * (1 - ease((y - 198) / 22))
            if fade < 0.01 { continue }
            layer(x, y, rotation: a + t * 9, alpha: fade, bounds: particleBounds) {
                if i.isMultiple(of: 5) {
                    star(0, 0, 6, bright)
                } else {
                    let width = 2 + abs(cos(t * 15 + a)) * 3
                    box(-width / 2, -4, width, 8, 1, bright, 1.3)
                }
            }
        }
    }

    func speed(_ f: Pose) {
        for side: Double in [-1, 1] {
            for i in 0..<3 {
                let t = (f.impact * 3.8 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let x = 180 + side * (55 + 12 * t)
                let y = 186 - t * 39 + 5 * side
                layer(x, y, rotation: side * 0.45, alpha: sin(.pi * t), bounds: particleBounds) {
                    if f.turbo {
                        bolt(0, 0, 0.68)
                    } else {
                        line([p(0, 0), p(0, -7)], ink, 5.4)
                        line([p(0, 0), p(0, -7)], mint, 2.4)
                    }
                }
            }
        }
    }

    func whip(_ f: Pose) {
        if f.age < 0.35 {
            let wind = ease(f.age / Motion.contact)
            let snap = ease((f.age - Motion.contact) / 0.23)
            let curl = sin(wind * .pi)
            let x = 302 - 32 * wind + snap * 52
            let y = 196 - 56 * wind + snap * 43
            let tipX = 268 - 52 * wind - 100 * snap
            let tipY = 171 - 45 * wind - 66 * curl - 48 * snap
            layer(alpha: (1 - snap) * (0.45 + wind * 0.55)) {
                let rope = CGMutablePath()
                rope.move(to: p(x, y))
                rope.addCurve(
                    to: p(197 + 10 * snap, 46 + 18 * curl),
                    control1: p(x - 9 - 60 * wind, y - 74),
                    control2: p(338 - 42 * wind, 23 + 13 * wind))
                rope.addCurve(
                    to: p(75 + 49 * wind, 85 - 12 * wind),
                    control1: p(124, 58 + 13 * curl),
                    control2: p(44 + 48 * wind, 26 + 17 * snap))
                rope.addCurve(
                    to: p(tipX, tipY),
                    control1: p(111 + 28 * wind, 158 - 27 * wind),
                    control2: p(212 - 41 * snap, 46 + 10 * wind))
                line(rope, ivory, 9)
                line(rope, ink, 6.8)
                line(rope, 0xfd651e, 3.8)
                line(rope, 0xffd251, 1.5)
                layer(x, y, rotation: 0.1 - 0.72 * wind) {
                    box(-6, -4, 12, 39, 5, 0xa69bff, 3.5, bottom: 0x6844d6)
                    for dy: Double in [10, 17, 24] {
                        line([p(-4, dy), p(4, dy - 3)], ink, 2.5)
                    }
                    box(-7, -5, 14, 9, 3, gold, 2.7)
                    box(-7, 29, 14, 8, 3, gold, 2.7)
                }
            }
        }
        let t = f.impact / 0.39
        guard t >= 0 && t < 1 else { return }
        let u = 1 - (1 - t) * (1 - t)
        let radius = (17 + 20 * u) * (1 - ease(t / 0.52))
        if radius > 0.3 {
            layer(218, 124, rotation: 0.3 * u, sx: radius, sy: radius) {
                let rays = (0..<18).map { i -> CGPoint in
                    let a = Double(i) * .pi / 9
                    let r = i.isMultiple(of: 2) ? 0.95 + 0.2 * sin(5 * a) : 0.48
                    return p(cos(a) * r, sin(a) * r)
                }
                shape(path(rays, closed: true), 0xffec41, 0.11, bottom: 0xff7c1f)
                star(0, 0, 0.5, ivory, turn: 0.25)
            }
        }
        for i in 0..<11 {
            let angle = Double(i) * 0.58 - 0.35
            let r = 11 + u * (49 + 21 * sin(angle * 4))
            let x = 218 + r * cos(angle)
            let y = 123 + r * sin(angle)
            star(
                x, y, (1 - t) * (i.isMultiple(of: 2) ? 8 : 5),
                i.isMultiple(of: 3) ? mint : gold, turn: angle + t)
        }
    }

    func combo(_ f: Pose) {
        let t = f.impact
        let v = f.reduced ? 1 : 0.82 + 0.18 * ease(t / 0.1) + 0.26 * sin(t * 19) * exp(-7 * t)
        let text = f.count < 2 ? "SNAP!" : "×\(f.count)"
        let width = max(60, Double(text.count) * 14 + 19)
        let spicy = f.count >= 5
        let fade = 1 - ease((t - 1.05) / 0.35)
        let x = f.reduced ? 180.0 : 83.0
        layer(x, 107 - (f.reduced ? 47 : 24 * ease(t / 0.42)), rotation: -0.14, sx: v, sy: v, alpha: fade) {
            box(-width / 2, -16, width, 36, 13, ink, 2, ivory)
            box(-width / 2, -18, width, 34, 13, spicy ? 0xff7190 : gold, 3)
            label(text, 0, -2, 21, ink)
            if spicy { bolt(width / 2, -13, 0.95, turn: 0.25) }
        }
    }
}
