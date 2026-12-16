import AppKit

enum Stage {
    static let size = CGSize(width: 360, height: 280)
    static let hit = CGRect(x: 108, y: 100, width: 144, height: 160)
    static let body = CGRect(x: 124, y: 100, width: 112, height: 126)
    static let controls = CGRect(x: 108, y: 228, width: 144, height: 32)

    static func button(at point: CGPoint) -> Mode? {
        guard controls.contains(point) else { return nil }
        return point.x < controls.midX ? .whip : .cheer
    }
}

extension Pen {
    func scene(_ f: Pose) {
        oval(180, 218, 48, 6, ink, alpha: 0.14)
        if f.cheering && !f.reduced { confetti(f) }
        if f.typing && !f.reduced { speed(f) }

        let lift = f.height
        layer(
            180 - 12 * f.recoil, 151 + f.nod - lift, rotation: -0.22 * f.recoil,
            sx: 1 + f.compression * 0.55, sy: 1 - f.compression
        ) {
            // Sleeves and the two ceramic feet sit behind the laptop.
            for side: Double in [-1, 1] {
                let t = f.typing ? (f.turbo ? 52.0 : 39.0) * f.impact : 16 * f.time
                let tapping = (f.typing || f.busy) && !f.reduced
                let hand = tapping ? (1 + sin(t) * side) * (f.typing ? 6.0 : 2.5) : 0
                let cheerLift = f.cheering && !f.reduced ? sin(.pi * unit(f.age / 0.55)) : 0
                let rise = f.startled && !f.reduced ? 1.0 : cheerLift
                let wrist = p((38 + rise * 21) * side, 49 - hand - rise * 39)
                layer(sx: side) {
                    box(19, 47, 19, 18, 8, 0xc3bbff, 3.8, bottom: 0x7160dd)
                    box(18, 58, 22, 10, 5, ivory, 3.2, bottom: 0xc2caf4)
                }
                let arm = CGMutablePath()
                arm.move(to: p(20 * side, 33))
                arm.addQuadCurve(to: wrist, control: p((35 + rise * 22) * side, 40 + rise * 4))
                line(arm, ink, 13)
                line(arm, 0x947dff, 6)
                layer(wrist.x, wrist.y, rotation: side * (-0.12 + rise * 0.6)) {
                    box(-9, -9, 18, 19, 8, ivory, 3.4, bottom: 0xbec9f4)
                    line([p(-3, 1), p(-3, 5)], 0x8690c5, 1.7)
                    line([p(2, 1), p(2, 5)], 0x8690c5, 1.7)
                }
            }
            box(-25, 22, 50, 37, 14, ivory, 4, bottom: 0xc6ceee)
            head(f)
        }
        laptop(f)
        if f.mode == .whip && !f.reduced { whip(f) }
        if f.cheering {
            message(f)
        } else if f.impact >= 0 && f.impact < Motion.timeout {
            combo(f)
        } else if f.done {
            layer(221, 106) {
                oval(0, 0, 13, 13, mint, 3.2)
                line([p(-6, 0), p(-1, 5), p(6, -5)], ink, 3.5)
            }
        }
        controls(f.mode)
    }

    func head(_ f: Pose) {
        let wiggle = f.reduced || f.idle ? 0 : sin(f.time * 3.2) * 0.09 + f.recoil * 0.72
        layer(-14, -29, rotation: -0.15 + wiggle) {
            line([p(0, 0), p(0, -11)], ink, 5.3)
            bolt(0, -15, 0.88)
        }
        for side: Double in [-1, 1] {
            layer(sx: side) {
                box(38, -13, 15, 29, 7, 0xb7a6ff, 4, bottom: 0x7460e5)
                line([p(49, -6), p(49, 4)], 0xd6cdff, 2.4)
            }
        }
        box(-45, -33, 90, 68, 27, ivory, 4.2, bottom: 0xc5cafe)
        box(-42, -30, 84, 58, 24, 0xffffff, 0, bottom: 0xe9ebff)
        box(-37, -22, 74, 49, 19, 0x6465aa, 1.5, 0xa9aed3, bottom: ink)
        box(-36, -20, 72, 46, 18, 0x292c50, 2.4, bottom: 0x0d1028)
        let gloss = CGMutablePath()
        gloss.move(to: p(-29, -9))
        gloss.addQuadCurve(to: p(-19, -16), control: p(-27, -16))
        gloss.addLine(to: p(-5, -16))
        line(gloss, 0x4c5076, 2.2)
        let eyes = f.turbo ? 0xffe457 : mint
        let looking = f.hover ? 0.0 : (f.busy || f.typing ? 3.0 : 0.8)
        let glance = f.reduced || f.hover || f.idle ? 0 : sin(f.time * 1.6) * 1.8
        layer(glance, looking) {
            for side: Double in [-1, 1] {
                layer(16 * side, 0, sx: side) {
                    if f.cheering || f.done && !f.startled && !f.typing {
                        let smile = CGMutablePath()
                        smile.move(to: p(-6, 3))
                        smile.addQuadCurve(to: p(6, 3), control: p(0, -11))
                        line(smile, eyes, 4.3)
                    } else if f.startled {
                        line([p(4, -6), p(-4, 0), p(4, 6)], gold, 4)
                    } else if f.blink {
                        line([p(-4, 3), p(4, 3)], eyes, 3.4)
                    } else if f.typing {
                        line([p(-5, -3), p(5, -8)], eyes, 3.6)
                        box(-3.5, -3, 7, 9, 3.4, eyes)
                    } else {
                        box(-4.3, -8, 8.6, 16, 4.3, eyes)
                        oval(-0.9, -4.8, 1.8, 1.5, 0xf1ffff)
                    }
                    oval(6, 10, 4.2, 1.8, f.cheering ? 0xff8bbb : 0x8977eb)
                }
            }
            if f.startled {
                oval(0, 9, 3.2, 4.3, gold)
            } else if f.cheering {
                let mouth = CGMutablePath()
                mouth.move(to: p(-6, 6))
                mouth.addQuadCurve(to: p(6, 6), control: p(0, 22))
                mouth.closeSubpath()
                shape(mouth, 0xff85ad, 1.5, 0xffc7d7)
            } else if f.typing {
                line([p(-3, 9), p(3, 9)], eyes, 2.3)
            } else {
                let smile = CGMutablePath()
                smile.move(to: p(-4, 7))
                smile.addQuadCurve(to: p(4, 7), control: p(0, 12))
                line(smile, eyes, 2.2)
            }
        }
        line([p(19, -27), p(23, -26.5)], 0xc9c9e6, 2)
    }

    func laptop(_ f: Pose) {
        let active = f.typing || f.busy
        let lid = CGMutablePath()
        lid.move(to: p(146, 187))
        lid.addQuadCurve(to: p(151, 182), control: p(145, 182))
        lid.addLine(to: p(209, 182))
        lid.addQuadCurve(to: p(214, 187), control: p(215, 182))
        lid.addLine(to: p(209, 216))
        lid.addLine(to: p(151, 216))
        lid.closeSubpath()
        shape(lid, 0x8786cb, 3.7, bottom: 0x474570)
        line([p(150, 187), p(151, 186), p(209, 186)], 0xb8b8ec, 1.8)
        box(137, 214, 86, 7, 3.5, 0xd4d8ff, 3)
        box(169, 214, 22, 3, 1.5, 0x777eae)
        let light = f.turbo ? gold : (active ? mint : 0xf3f4ff)
        line([p(171, 194), p(177, 199), p(171, 204)], light, 3.3)
        if active || !f.blink { line([p(181, 204), p(189, 204)], light, 3) }
        oval(201, 209, 1.6, 1.6, active ? mint : 0xc3b9ff)
    }

    func controls(_ mode: Mode) {
        layer(108, 228) {
            box(0, 0, 144, 32, 16, ink, 1.6, 0xf7f5ff)
            let selected = mode == .whip ? 3.0 : 72.0
            box(selected, 3, 69, 26, 13, mode == .whip ? 0xffd24f : mint)
            let left = mode == .whip ? ink : 0xf4f3ff
            let right = mode == .cheer ? ink : 0xf4f3ff
            let loop = CGMutablePath()
            loop.move(to: p(14, 21))
            loop.addCurve(to: p(17, 11), control1: p(25, 18), control2: p(24, 8))
            loop.addCurve(to: p(24, 17), control1: p(11, 14), control2: p(16, 21))
            line(loop, left, 1.7)
            label("Whip", 44, 15.5, 12.5, left)
            shape(
                path(
                    [
                        p(87, 8), p(88.8, 14), p(94, 16), p(88.8, 17.7), p(87, 23), p(85.3, 18),
                        p(80, 16), p(85.3, 14),
                    ], closed: true), right)
            oval(92, 10, 1.4, 1.4, right)
            label("Cheer", 115, 15.5, 12.5, right)
        }
    }
}
