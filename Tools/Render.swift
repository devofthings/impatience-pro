import AppKit
import ImageIO

func render(_ name: String, _ w: Int, _ h: Int, _ scale: Double, _ draw: (Pen) -> Void) {
    autoreleasepool {
        let c = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x: 0, y: Double(h))
        c.scaleBy(x: scale, y: -scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: true)
        draw(Pen(c: c))
        NSGraphicsContext.restoreGraphicsState()
        let url = URL(fileURLWithPath: name) as CFURL
        let png = CGImageDestinationCreateWithURL(url, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(png, c.makeImage()!, nil)
        precondition(CGImageDestinationFinalize(png))
    }
}

func appIcon(_ pen: Pen) {
    pen.box(10, 10, 108, 108, 24, 0xb7a3ff, 1, 0x8065ed, bottom: 0x6847ed)
    pen.layer(64, 68, sx: 0.84, sy: 0.84) {
        let motion = Motion()
        pen.head(motion.frame(at: 0.5))
        pen.star(40, -33, 9, 0xffdb4d, turn: 0.25)
        pen.star(53, -43, 4, mint, turn: 0.25)
        pen.star(-46, 34, 6, mint, turn: 0.2)
    }
}

@main
struct Render {
    static func main() {
        let action = CommandLine.arguments.dropFirst().first
        if action == "icon" {
            for n in [16, 32, 128, 256, 512] {
                for k in 1...2 {
                    let s = n * k
                    let name = "Build/Whip.iconset/icon_\(n)x\(n)" + (k == 2 ? "@2x" : "") + ".png"
                    render(name, s, s, Double(s) / 128, appIcon)
                }
            }
        } else if action == "movie" {
            var motion = Motion()
            let whip = [36, 75, 97, 116, 132]
            let cheer = [222, 324, 426, 528, 630]
            let length = 750
            var track = [Double](repeating: 0, count: length * Sound.rate / 60)
            for i in 0..<length {
                let t = Double(i) / 60
                if whip.contains(i) || cheer.contains(i) {
                    if cheer.contains(i) { motion.select(.cheer) }
                    motion.tap(at: t)
                    let variant = [0, 2, 4, 7][(motion.streak - 1) % 4]
                    let audio = Sound.samples(motion.mode, variant: variant)
                    for j in audio.indices {
                        track[Sound.rate * i / 60 + j] += audio[j] * (motion.mode == .whip ? 0.94 : 0.43)
                    }
                }
                render("Build/frames/\(i).png", 1080, 840, 3) { pen in
                    pen.box(0, 0, 360, 280, 0, 0x302b49, bottom: 0x171629)
                    pen.scene(motion.frame(at: t))
                    let switchOver = ease((t - 2.95) / 0.67)
                    let exit = ease((t - 11.05) / 0.65)
                    let x = 151 + 72 * switchOver + 66 * (1 - ease(t / 0.55)) + 74 * exit
                    let y = 247 + 22 * (1 - ease(t / 0.55)) - 14 * sin(switchOver * .pi) + 35 * exit
                    let since = t - motion.lastTap
                    let scale = 1 - 0.23 * sin(.pi * unit(since / 0.17))
                    if since < 0.24 {
                        let r = 6 + since * 90
                        pen.layer(x, y, alpha: 1 - since / 0.24) {
                            pen.line(
                                CGPath(
                                    ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r), transform: nil
                                ), ivory, 1.3)
                        }
                    }
                    pen.layer(x, y, rotation: -0.22, sx: scale, sy: scale, alpha: 1 - exit) {
                        pen.shape(
                            pen.path(
                                [
                                    p(0, 0), p(0, 18), p(4, 14), p(7, 21), p(10, 19.5),
                                    p(7, 13), p(13, 13),
                                ], closed: true), 0xffffff, 1.25, ink)
                    }
                }
            }
            try! Sound.wave(track).write(to: URL(fileURLWithPath: "Build/effects.wav"))
        } else {
            render("Build/preview.png", 1440, 1120, 2) { pen in
                for i in 0..<4 {
                    pen.layer(Double(i % 2) * 360, Double(i / 2) * 280) {
                        pen.box(0, 0, 360, 280, 0, i == 1 || i == 2 ? 0x24232b : 0xf3f2f5)
                        var motion = Motion(mode: i >= 2 ? .cheer : .whip)
                        if i > 0 { motion.tap(at: 1, favorite: i == 2 ? .losJetzt : .komOp) }
                        pen.scene(motion.frame(at: i == 1 ? 1.15 : 1.59))
                    }
                }
            }
            render("Build/gallery.png", 1080, 840, 1) { pen in
                for i in 0..<9 {
                    pen.layer(Double(i % 3) * 360, Double(i / 3) * 280) {
                        pen.box(0, 0, 360, 280, 0, i.isMultiple(of: 2) ? 0x1e1e1e : 0xffffff)
                        var m = Motion(mode: i >= 4 ? .cheer : .whip)
                        if i < 4 {
                            for n in 0..<5 { m.tap(at: Double(n) / 4) }
                        } else {
                            m.tap(at: 1, favorite: Cheer.allCases[i - 4])
                        }
                        pen.scene(m.frame(at: i < 4 ? [1.05, 1.19, 1.29, 1.71][i] : 1.72))
                    }
                }
            }
        }
    }
}
