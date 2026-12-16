import AVFoundation
import AppKit

@main
struct Check {
    static var count = 0

    static func check(_ value: @autoclosure () -> Bool, _ why: String) {
        guard value() else { fatalError("FAIL: " + why) }
        count += 1
        print("PASS  " + why)
    }

    static func main() throws {
        NSApplication.shared.setActivationPolicy(.accessory)
        var m = Motion()
        check(!m.frame(at: 0).busy && !m.frame(at: 0).typing, "idle at boot")
        check(m.frame(at: 0).frameDelay > 4, "resting robot waits for blink")
        check(m.frame(at: 4.55).blink && m.frame(at: 4.55).frameDelay < 0.18, "eyes reopen after blink")
        check(m.frame(at: 0, hover: true).frameDelay < 0.12, "hover resumes animation")
        m.tap(at: 1)
        check(m.frame(at: 1.1).frameDelay <= 1.0 / 60, "swing still renders at full speed")
        check(!m.frame(at: 1.04).startled && m.frame(at: 1.14).startled, "reaction follows the swing")
        check(m.frame(at: 1.30).height > 22 && m.frame(at: 1.8).height == 0, "jump and landing")
        m.tap(at: 1.35)
        check(m.frame(at: 1.38).height > 0, "second swing keeps the previous landing")
        for t in [1.50, 1.65, 1.80] { m.tap(at: t) }
        check(m.frame(at: 2.4).turbo && m.best == 5, "fifth tap activates turbo")
        m.tap(at: 4)
        check(m.best == 5 && m.streak == 1, "combo times out and keeps record")
        m.select(.cheer)
        for word in ["¡VAMOS!", "LOS JETZT!", "YALLAH!", "DAI!", "KOM OP!", "¡VAMOS!"] {
            m.tap(at: 5)
            let f = m.frame(at: 5.1)
            check(f.cheering && !f.startled && f.cheer.title == word, "cycle " + word)
        }
        m.tap(at: 6, favorite: .komOp)
        check(Cheer.yallah.recording == "ar-yallah" && Cheer.yallah.title == "YALLAH!", "Yallah plays the Arabic recording")
        m.tap(at: 7, favorite: .komOp)
        check(m.cheer == .komOp, "favorite stays fixed")
        let reduced = m.frame(at: 7.09, reduced: true)
        check(reduced.height == 0 && reduced.recoil == 0 && reduced.nod == 0, "quiet pose for reduced motion")
        m.activity("start", at: 9)
        check(m.frame(at: 9).busy && !m.frame(at: 1810).busy, "stale activity expires")
        m.activity("finish", at: 10)
        check(!m.frame(at: 10).busy && m.frame(at: 10).done && !m.frame(at: 13).done, "turn completion")
        m.activity("cancel", at: 11)
        check(!m.frame(at: 11).done, "cancel clears checkmark")

        for mode: Mode in [.whip, .cheer] {
            for variant in [0, 2, 4, 7] {
                let samples = Sound.samples(mode, variant: variant)
                let data = Sound.wave(samples)
                let peak = samples.map { abs($0) }.max()!
                check(
                    peak > 0.1 && peak < 0.9 && samples.first == 0 && samples.last == 0,
                    "\(mode) \(variant) audio finite with headroom")
                let clip = NSSound(data: data)
                check(
                    (clip?.duration ?? 0) > 0.44 && data.count == 44 + samples.count * 2,
                    "Mac decodes \(mode) \(variant)")
            }
        }

        let folder = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "Source/Voices")
        var voices = CheerVoices(folder: folder)
        var recordings = Set<Data>()
        var first = [Cheer: NSSound]()
        for cheer in Cheer.allCases {
            for take in 1...2 {
                let name = "\(cheer.recording)-\(take).wav"
                let url = folder.appendingPathComponent(name)
                let data = try Data(contentsOf: url)
                let audio = try AVAudioFile(forReading: url)
                check(recordings.insert(data).inserted, "distinct take for " + name)
                check(audio.fileFormat.channelCount == 1 && audio.fileFormat.sampleRate == 48000, "48 kHz mono " + name)
                let clip = voices.next(for: cheer)!
                check((0.4...1.1).contains(clip.duration), "Mac decodes " + name + " within the animation")
                if take == 1 { first[cheer] = clip }
                else { check(first[cheer] !== clip, "pinned phrase alternates " + cheer.title) }
            }
        }
        for cheer in Cheer.allCases {
            check(voices.next(for: cheer) === first[cheer], "independent rotation for " + cheer.title)
        }
        var missing = CheerVoices(folder: nil)
        check(missing.next(for: .vamos) == nil, "missing voices leave the chime available")

        let second = CGRect(x: -1920, y: 1080, width: 1920, height: 1040)
        var place = Placement(horizontal: 1, vertical: 1)
        for factor in [0.75, 1, 1.25] {
            for point in [p(-9000, 9000), p(9000, -9000), p(-1050, 1600)] {
                place.drag(to: point, in: second, scale: factor)
                let hit = place.hitFrame(in: second, on: second, scale: factor)
                let frame = place.stageFrame(for: hit, scale: factor)
                check(
                    second.contains(frame) && frame.contains(hit) && frame.midX == hit.midX,
                    "multi-display layout at \(factor)×")
            }
        }

        let suite = "app.codexwhip.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "muted")
        let control = Companion(defaults: defaults)
        control.host = NSScreen.main!.visibleFrame
        control.screen = control.host
        control.layout()
        control.touch.orderFrontRegardless()
        control.overlay.orderFrontRegardless()
        control.paint()
        defer { control.hide() }
        check(
            control.overlay.ignoresMouseEvents && !control.touch.ignoresMouseEvents, "effects do not eat clicks"
        )
        check(
            control.touch.isVisible && control.overlay.isVisible && !control.touch.canBecomeKey,
            "nonactivating overlay")
        check(
            control.art.bounds.size == Stage.size && control.pad.bounds.size == Stage.hit.size,
            "art and target geometry")
        func send(_ type: NSEvent.EventType, _ x: Double, _ y: Double) {
            let e = NSEvent.mouseEvent(
                with: type, location: p(x, y), modifierFlags: [], timestamp: control.now,
                windowNumber: control.touch.windowNumber, context: nil, eventNumber: 1, clickCount: 1,
                pressure: 1)!
            control.touch.sendEvent(e)
        }
        send(.leftMouseDown, 105, 14)
        send(.leftMouseUp, 105, 14)
        check(
            control.motion.mode == .cheer && control.motion.cheer == .vamos && control.motion.streak == 1,
            "Cheer button fires")
        send(.leftMouseDown, 70, 100)
        send(.leftMouseUp, 70, 100)
        check(control.motion.cheer == .losJetzt && control.motion.streak == 2, "body repeats the selected mode")
        let before = control.touch.frame
        send(.leftMouseDown, 72, 100)
        send(.leftMouseDragged, 5, 142)
        send(.leftMouseUp, 72, 100)
        check(control.touch.frame != before && control.motion.streak == 2, "drag moves without triggering")
        let again = Companion(defaults: defaults)
        check(
            again.motion.mode == .cheer && again.placement.horizontal == control.placement.horizontal,
            "mode and position restore")
        let submenu = control.makeMenu().item(withTitle: "Cheer phrase")!.submenu!
        submenu.performActionForItem(at: 6)
        check(control.favorite == .komOp, "menu chooses Dutch")
        send(.leftMouseDown, 35, 16)
        send(.leftMouseUp, 35, 16)
        check(control.motion.mode == .whip && control.motion.streak == 1, "Whip button resets combo")
        control.hide()
        check(control.follow == nil, "hidden mode stops checking window position")
        check(
            !control.touch.isVisible && !control.overlay.isVisible && control.nextFrame?.isValid != true,
            "hidden overlay stops drawing")

        let receiver = Activity()
        var received = [String]()
        receiver.observe { received.append($0) }
        let hooksPath = URL(fileURLWithPath: "Marketplace/plugins/impatience-activity/hooks/hooks.json")
        let input = try Data(contentsOf: hooksPath)
        let object = try JSONSerialization.jsonObject(with: input) as! [String: Any]
        let hooks = object["hooks"] as! [String: [[String: [[String: Any]]]]]
        for (hook, signal) in [
            ("UserPromptSubmit", "start"), ("Stop", "finish"), ("Interrupt", "cancel"),
            ("SessionEnd", "cancel"),
        ] {
            let shell = Process()
            shell.executableURL = URL(fileURLWithPath: "/bin/sh")
            shell.arguments = ["-c", hooks[hook]![0]["hooks"]![0]["command"] as! String]
            let previous = received.count
            let pipe = Pipe()
            shell.standardOutput = pipe
            shell.standardInput = FileHandle.nullDevice
            try shell.run()
            shell.waitUntilExit()
            let end = Date().addingTimeInterval(1)
            while received.count == previous && Date() < end {
                RunLoop.current.run(until: Date().addingTimeInterval(0.01))
            }
            check(
                shell.terminationStatus == 0 && pipe.fileHandleForReading.readDataToEndOfFile().isEmpty
                    && received.count == previous + 1 && received.last == signal,
                hook + " delivers a local signal with no output")
        }
        withExtendedLifetime(receiver) {}
        print("Passed \(count) checks. No failures.")
    }
}
