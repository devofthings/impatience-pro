import AppKit

enum Sound {
    static let rate = 44100
    static let tau = 2 * Double.pi

    // A repeatable source keeps the transients identical across renderers.
    private struct Noise {
        var seed: UInt64 = 5127
        var low = 0.0
        var mid = 0.0
        mutating func next() -> Double {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1
            let sample = Double(seed >> 40) / 8388608.0 - 1
            low += (sample - low) * 0.043
            mid += (sample - mid) * 0.55
            return sample
        }
    }

    static func samples(_ mode: Mode, variant: Int) -> [Double] {
        let duration = mode == .whip ? 0.66 : 0.47
        let ratio = pow(2, Double(variant) / 12)
        var noise = Noise()
        let notes = [523.25, 659.25, 783.99, 1046.5]
        let length = Int(Double(rate) * duration)
        return (0..<length).map { i in
            let t = Double(i) / Double(rate)
            let white = noise.next()
            var s = 0.0
            if mode == .whip {
                // A moving rush of air, a short sharp snap and a low body.
                let a = t - Motion.contact
                let envelope = exp(-pow((a + 0.018) / 0.046, 2))
                s = (noise.mid - noise.low) * envelope * 0.34
                s += sin(tau * (305 * t + 3700 * t * t)) * 0.024 * envelope
                if a >= 0 {
                    let b = a * ratio
                    s += (white - noise.low) * 0.88 * exp(-66 * b)
                    s += noise.mid * 0.44 * exp(-21 * b)
                    s += sin(tau * (147 * b + 3.3 * (1 - exp(-90 * b)))) * 0.52 * exp(-40 * b)
                    if b > 0.014 { s += (white - noise.mid) * 0.37 * exp(-65 * (b - 0.014)) }
                }
                // Little mechanical key clicks follow the reaction.
                for k in 0..<4 {
                    let dt = a - 0.205 - 0.058 * Double(k)
                    if dt >= 0 {
                        let key = sin(tau * dt * (k.isMultiple(of: 2) ? 990 : 1290) * ratio)
                        s += (0.09 * key + 0.13 * white) * exp(-115 * dt)
                    }
                }
            } else {
                for (j, hz) in notes.enumerated() {
                    let u = t - Double(j) * 0.048
                    if u >= 0 {
                        let phase = tau * hz * ratio * u
                        let env = (1 - exp(-950 * u)) * exp(-16 * u)
                        s += (sin(phase) + 0.22 * sin(phase * 2.01)) * 0.23 * env
                    }
                }
            }
            let remaining = Double(length - 1 - i) / Double(rate)
            return 0.83 * tanh(s) * ease(t / 0.003) * ease(remaining / 0.03)
        }
    }

    static func wave(_ samples: [Double]) -> Data {
        var data = Data()
        func ascii(_ s: String) { data.append(contentsOf: s.utf8) }
        func number<T: FixedWidthInteger>(_ x: T) {
            var n = x.littleEndian
            withUnsafeBytes(of: &n) { data.append(contentsOf: $0) }
        }
        let length = UInt32(samples.count * 2)
        ascii("RIFF")
        number(length + 36)
        ascii("WAVEfmt ")
        number(UInt32(16))
        number(UInt16(1))
        number(UInt16(1))
        number(UInt32(rate))
        number(UInt32(rate * 2))
        number(UInt16(2))
        number(UInt16(16))
        ascii("data")
        number(length)
        let pcm = samples.map { Int16(max(-1, min(1, $0)) * 32767).littleEndian }
        pcm.withUnsafeBytes { data.append(contentsOf: $0) }
        return data
    }
}

struct CheerVoices {
    private var clips = [Cheer: [NSSound]]()
    private var index = [Cheer: Int]()

    init(folder: URL? = Bundle.main.resourceURL?.appendingPathComponent("Voices")) {
        guard let folder else { return }
        for cheer in Cheer.allCases {
            clips[cheer] = (1...2).compactMap { take in
                let url = folder.appendingPathComponent("\(cheer.recording)-\(take).wav")
                guard let data = try? Data(contentsOf: url) else { return nil }
                return NSSound(data: data)
            }
        }
    }

    // Keep a separate rotation for every language, including pinned favorites.
    mutating func next(for cheer: Cheer) -> NSSound? {
        guard let choices = clips[cheer], !choices.isEmpty else { return nil }
        let current = index[cheer, default: 0]
        index[cheer] = (current + 1) % choices.count
        return choices[current]
    }
}

final class Feedback {
    private var voices = CheerVoices()
    private var spoken: NSSound?
    private var playing = [NSSound]()
    private var bank = [Mode: [Data]]()

    init() {
        for mode: Mode in [.whip, .cheer] {
            bank[mode] = [0, 2, 4, 7].map { Sound.wave(Sound.samples(mode, variant: $0)) }
        }
    }

    func silence() {
        playing.forEach { $0.stop() }
        playing.removeAll()
        spoken?.stop()
        spoken = nil
    }

    func play(_ motion: Motion, volume: Float, voice: Bool) {
        guard volume > 0 else { return }
        spoken?.stop()
        spoken = nil
        playing.removeAll { !$0.isPlaying }
        if playing.count >= 4 { playing.removeFirst().stop() }
        let index = max(0, motion.streak - 1) % 4
        if let data = bank[motion.mode]?[index], let clip = NSSound(data: data) {
            clip.volume = volume * (motion.mode == .cheer ? (voice ? 0.43 : 0.67) : 0.94)
            playing.append(clip)
            clip.play()
        }
        guard voice, motion.mode == .cheer, let line = voices.next(for: motion.cheer) else { return }
        spoken = line
        line.currentTime = 0
        line.volume = volume
        line.play()
    }
}
