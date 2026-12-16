import Foundation

func unit(_ value: Double) -> Double { min(1, max(0, value)) }

func ease(_ value: Double) -> Double {
    let v = unit(value)
    return v * v * (3 - 2 * v)
}

enum Mode: String { case whip, cheer }

enum Cheer: Int, CaseIterable {
    case vamos, losJetzt, yallah, dai, komOp

    var title: String {
        switch self {
        case .vamos: return "¡VAMOS!"
        case .losJetzt: return "LOS JETZT!"
        case .yallah: return "YALLAH!"
        case .dai: return "DAI!"
        case .komOp: return "KOM OP!"
        }
    }

    var recording: String {
        switch self {
        case .vamos: return "es-ES-vamos"
        case .losJetzt: return "de-DE-los-jetzt"
        case .yallah: return "ar-yallah"
        case .dai: return "it-IT-dai"
        case .komOp: return "nl-NL-kom-op"
        }
    }
}

struct Motion {
    static let contact = 0.115
    static let timeout = 1.4
    private(set) var lastTap = -100.0
    private(set) var previousTap = -100.0
    private(set) var streak = 0
    private(set) var best = 0
    private(set) var started = -100.0
    private(set) var finished = -100.0

    private(set) var mode: Mode
    private(set) var cheer = Cheer.vamos
    private var next = 0

    init(mode: Mode = .whip, best: Int = 0) {
        self.mode = mode
        self.best = best
    }

    mutating func select(_ newMode: Mode) {
        guard newMode != mode else { return }
        mode = newMode
        lastTap = -100
        previousTap = -100
        streak = 0
    }

    mutating func tap(at now: Double, favorite: Cheer? = nil) {
        if mode == .cheer {
            cheer = favorite ?? Cheer.allCases[next]
            if favorite == nil { next = (next + 1) % Cheer.allCases.count }
        }
        streak = now - lastTap < Self.timeout ? min(9999, streak + 1) : 1
        best = max(best, streak)
        previousTap = lastTap
        lastTap = now
    }

    mutating func activity(_ event: String, at now: Double) {
        if event == "start" {
            started = now
            finished = -100
        } else {
            started = -100
            finished = event == "finish" ? now : -100
        }
    }

    func frame(at now: Double, reduced: Bool = false, hover: Bool = false) -> Pose {
        Pose(
            time: now, age: now - lastTap, prior: now - previousTap, count: streak,
            busy: started >= 0 && now - started < 1800, done: now - finished < 2,
            reduced: reduced, hover: hover, mode: mode, cheer: cheer)
    }
}

struct Pose {
    let time: Double
    let age: Double
    let prior: Double
    let count: Int
    let busy: Bool
    let done: Bool
    let reduced: Bool
    let hover: Bool
    let mode: Mode
    let cheer: Cheer
    var cheering: Bool { mode == .cheer && age < 1.65 }
    var idle: Bool { age >= 1.8 && !done && !busy && !hover }

    // A quick second click can start the next swing before the last one lands.
    var impact: Double {
        mode == .cheer ? age : (age < Motion.contact ? prior : age) - Motion.contact
    }
    var startled: Bool { mode == .whip && impact >= 0 && impact < 0.23 }
    var typing: Bool { impact >= (mode == .cheer ? 0.6 : 0.23) && impact < 1.58 }
    var turbo: Bool { typing && count >= 5 }
    var recoil: Double {
        guard !reduced && impact >= 0 && impact < 0.7 else { return 0 }
        if cheering { return -0.5 * sin(11 * age) * (1 - ease(age / 0.7)) }
        return sin(impact * 25) * exp(-impact * 8)
    }
    var height: Double {
        guard !reduced else { return 0 }
        if cheering {
            let t = unit(age / 0.58)
            return 15 * abs(sin(2 * .pi * t)) * (1 - 0.65 * t)
        }
        let u = unit((impact - 0.035) / 0.31)
        let bounce = unit((impact - 0.345) / 0.13)
        return 4 * (24 * u * (1 - u) + 4 * bounce * (1 - bounce))
    }
    var compression: Double {
        if reduced || impact < 0 || cheering { return 0 }
        let squash = max(0, 1 - abs(impact - 0.025) / 0.04)
        let land = max(0, 1 - abs(impact - 0.35) / 0.06)
        return 0.15 * squash - height * 0.003 + 0.1 * land
    }
    var nod: Double {
        if reduced || idle { return 0 }
        if typing { return 1.6 * sin(36 * impact) }
        return 1.65 * sin(3.2 * time) - (hover ? 2 : 0)
    }
    var blink: Bool {
        !reduced && !typing && !startled && !done && time.truncatingRemainder(dividingBy: 4.7) > 4.53
    }
    // At rest the only changing feature is the blink. Sleep between its two edges.
    var frameDelay: Double {
        if reduced { return age < 1.9 || done ? 1.0 / 15 : 4.7 }
        if age < 0.55 { return 1.0 / 60 }
        if age < 1.8 || done { return 1.0 / 30 }
        if busy { return 1.0 / 15 }
        if hover { return 1.0 / 9 }
        let phase = time.truncatingRemainder(dividingBy: 4.7)
        return max(0.01, (blink ? 4.705 : 4.535) - phase)
    }
}
