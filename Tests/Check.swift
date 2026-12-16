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
        checkFeedback()
        checkTapDetector()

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

        let windowPID: pid_t = 175
        func row(_ rect: CGRect, pid: pid_t = 175, layer: Int = 0, alpha: CGFloat = 1) -> [String: Any] {
            [
                kCGWindowOwnerPID as String: pid, kCGWindowLayer as String: layer,
                kCGWindowAlpha as String: alpha, kCGWindowBounds as String: rect.dictionaryRepresentation,
            ]
        }
        let window = CGRect(x: 120, y: 30, width: 900, height: 640)
        let ignored = [
            row(window, pid: 181), row(window, layer: 3), row(window, alpha: 0),
            row(CGRect(x: 40, y: 80, width: 120, height: 65)),
        ]
        check(Placement.window(in: ignored, pid: windowPID, top: 1000) == nil,
              "skip another process, floating panels, transparent windows and popovers")
        let stacked = ignored + [row(window), row(window.offsetBy(dx: 30, dy: 20))]
        check(Placement.window(in: stacked, pid: windowPID, top: 1000)
              == CGRect(x: 120, y: 330, width: 900, height: 640),
              "frontmost usable window is converted to Mac screen coordinates")

        let suite = "app.codexwhip.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "muted")
        var front: FrontApp?
        let control = Companion(defaults: defaults) { front }
        defer { control.hide() }
        let screen = NSScreen.main!.visibleFrame
        let frame = screen.insetBy(dx: 30, dy: 30)
        var bounds: CGRect? = frame
        let claude = FrontApp(bundleID: "com.anthropic.claudefordesktop", name: "Claude") { bounds }
        let terminal = FrontApp(bundleID: "com.apple.Terminal", name: "Terminal") { frame }
        func visibilityMenu() -> NSMenu { control.makeMenu().item(withTitle: "Visibility")!.submenu! }
        func choose(_ menu: NSMenu, _ title: String) {
            let index = menu.indexOfItem(withTitle: title)
            check(index >= 0, "menu offers " + title)
            menu.performActionForItem(at: index)
        }
        func visible() -> Bool { control.touch.isVisible && control.overlay.isVisible }
        func hidden() -> Bool { !control.touch.isVisible && !control.overlay.isVisible }
        check(control.visibility == .focused, "new installs default to focused windows")
        for id in ["com.openai.codex", "com.openai.chat", "com.openai.ChatGPT",
                   "COM.ANTHROPIC.CLAUDEFORDESKTOP", "com.anthropic.claude-code"] {
            front = FrontApp(bundleID: id, name: "Host") { frame }
            control.refresh()
            check(visible() && control.host == frame, "follows " + id)
        }
        for id in ["com.anthropic.claude-code-url-handler", "com.anthropic.claudefordesktop.helper",
                   "com.openai.codex.other", "com.apple.Terminal"] {
            front = FrontApp(bundleID: id, name: "Other") { frame }
            control.refresh()
            check(hidden() && control.follow == nil, "ignores " + id)
        }
        front = nil
        _ = control.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
        check(hidden() && control.follow == nil, "reopen respects focus with no front app")
        check(control.makeMenu().item(withTitle: "Whip") == nil, "waiting menu avoids invisible actions")
        front = claude
        control.refresh()
        check(visible() && control.follow?.isValid == true, "Claude starts window tracking")
        bounds = nil
        control.refresh()
        check(hidden() && control.nextFrame?.isValid != true && control.follow?.isValid == true,
              "minimizing Claude stops drawing but keeps watching for restore")
        bounds = frame.insetBy(dx: 20, dy: 20)
        control.follow?.fire()
        check(visible() && control.host == bounds, "Claude restores without an app activation")
        bounds = frame.offsetBy(dx: 90000, dy: 0)
        control.refresh()
        check(hidden(), "offscreen windows do not move the robot to another app")
        bounds = frame
        control.refresh()
        control.overlay.orderOut(nil)
        control.refresh()
        check(visible(), "restores a missing artwork panel")
        choose(visibilityMenu(), "Always visible")
        let fixed = control.touch.frame
        check(visible() && control.host == screen && control.follow == nil, "always visible anchors to screen")
        check(control.touch.level == .floating && control.overlay.level == .floating
              && !control.overlay.canBecomeKey && !control.overlay.canBecomeMain && !control.touch.canBecomeMain,
              "both panels float without taking keyboard focus")
        front = terminal
        control.refresh()
        check(visible() && control.touch.frame == fixed, "switching to Terminal keeps the robot in place")
        front = nil
        control.refresh()
        check(visible() && control.follow == nil, "always visible needs no foreground window")
        check(defaults.bool(forKey: "allApps") && Companion(defaults: defaults).visibility == .always,
              "previous Show in all apps preference survives relaunch")
        check(visibilityMenu().item(withTitle: "Always visible")?.state == .on
              && visibilityMenu().item(withTitle: "Only when focused")?.state == .off,
              "only always visible has a checkmark")
        choose(control.makeMenu(), "Hide robot")
        front = claude
        control.refresh()
        check(hidden() && control.follow == nil, "manual hide wins even in always visible mode")
        choose(control.makeMenu(), "Show robot")
        check(visible(), "manual show restores robot")
        front = terminal
        choose(visibilityMenu(), "Only when focused")
        check(hidden() && !defaults.bool(forKey: "allApps"), "focus change takes effect immediately")
        check(visibilityMenu().item(withTitle: "Only when focused")?.state == .on
              && visibilityMenu().item(withTitle: "Always visible")?.state == .off,
              "only focused has a checkmark")
        choose(visibilityMenu(), "Also follow Terminal")
        check(visible() && control.extraApps == [terminal.bundleID], "opt in to a terminal for Claude Code")
        check(Companion(defaults: defaults).extraApps == [terminal.bundleID], "terminal choice persists")
        front = nil
        control.refresh()
        check(hidden(), "leaving the selected terminal hides the robot")
        front = terminal
        control.refresh()
        choose(visibilityMenu(), "Also follow Terminal")
        check(hidden() && control.extraApps.isEmpty, "remove the terminal and immediately hide")
        front = claude
        control.refresh()
        check(control.makeMenu().item(withTitle: "Claude Code activity…") != nil
              && control.makeMenu().item(withTitle: "Codex activity…") != nil, "both activity menus available")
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

        func tapsMenu() -> NSMenu { control.makeMenu().item(withTitle: "Mac taps")!.submenu! }
        check(control.macTapAction == .off && tapsMenu().item(withTitle: "Off")?.state == .on,
              "Mac taps require opt-in")
        choose(tapsMenu(), "Cheer")
        choose(tapsMenu(), "More sensitive")
        check(control.macTapAction == .cheer && tapsMenu().item(withTitle: "More sensitive")?.state == .on,
              "Mac tap action and sensitivity persist while hidden")
        control.motion = Motion()
        control.macTapped()
        check(control.motion.streak == 0, "hidden robot ignores Mac taps")
        choose(tapsMenu(), "Off")
        control.refresh()
        control.macTapped()
        check(visible() && control.motion.streak == 0, "disabled Mac taps have no effect")
        // Supply detected taps directly so the checks never need real motion hardware.
        defaults.set(MacTapAction.cheer.rawValue, forKey: "macTaps")
        control.macTapped()
        check(control.motion.mode == .cheer && control.motion.cheer == .komOp && control.motion.streak == 1,
              "Mac tap uses Cheer with the pinned phrase")
        control.macTapped()
        check(control.motion.streak == 1, "an immediate second signal cannot double the action")
        control.motion = Motion(mode: .cheer)
        defaults.set(MacTapAction.repeatSelection.rawValue, forKey: "macTaps")
        control.macTapped()
        check(control.motion.mode == .cheer && control.motion.streak == 1, "Mac tap repeats selected action")
        control.motion = Motion(mode: .cheer)
        defaults.set(MacTapAction.whip.rawValue, forKey: "macTaps")
        control.pad.dragging = true
        control.macTapped()
        check(control.motion.streak == 0, "dragging suppresses Mac taps")
        control.pad.dragging = false
        control.macTapped()
        check(control.motion.mode == .whip && control.motion.streak == 1, "Mac tap uses Whip")
        control.hide()

        try checkHooks(.codex, name: "impatience-activity", cancel: "Interrupt")
        try checkHooks(.claude, name: "impatience-pro-activity", cancel: "StopFailure")
        print("Passed \(count) checks. No failures.")
    }

    static func checkFeedback() {
        final class SlowOutput: AudioOutput {
            let started = DispatchSemaphore(value: 0)
            let resume = DispatchSemaphore(value: 0)
            let finished = DispatchSemaphore(value: 0)
            var events = [String]()
            var blockedUI = false
            func prepare() {
                blockedUI = Thread.isMainThread
                started.signal()
                if resume.wait(timeout: .now() + 2) != .success { blockedUI = true }
            }
            func silence() { events.append("stop") }
            func play(_ motion: Motion, volume: Float, voice: Bool) {
                blockedUI = blockedUI || Thread.isMainThread
                events.append(motion.mode.rawValue)
                if motion.mode == .cheer { finished.signal() }
            }
        }
        let output = SlowOutput()
        let feedback = Feedback(output: output)
        feedback.prepare(at: 0)
        check(output.started.wait(timeout: .now() + 1) == .success, "audio warmup starts")
        feedback.play(Motion(), volume: 1, voice: false)
        feedback.silence()
        feedback.play(Motion(), volume: 0, voice: false)
        feedback.play(Motion(mode: .cheer), volume: 1, voice: true)
        output.resume.signal()
        check(output.finished.wait(timeout: .now() + 1) == .success && !output.blockedUI,
              "slow audio startup and playback leave the UI thread free")
        check(output.events == ["stop", "cheer"], "silence cancels queued audio and zero volume stays quiet")
    }

    static func checkTapDetector() {
        var report = [UInt8](repeating: 0, count: 22)
        report[8] = 1
        report[11] = 128
        report[16] = 255
        report[17] = 255
        check(report.withUnsafeBytes { MacTaps.vector(in: $0) } == SIMD3(1, 0.5, -1),
              "motion report decodes signed, unaligned axes")
        report.removeLast()
        check(report.withUnsafeBytes { MacTaps.vector(in: $0) } == nil, "reject truncated sensor reports")
        let rest = SIMD3(0.0, 0, -1)
        let detector = TapDetector(sensitive: false)
        check(!detector.acceleration(rest, at: 0) && !detector.ready, "requires both motion sensors")
        func sample(_ i: Int, z: Double = 0, spin: Double = 0, using d: TapDetector) -> Bool {
            let now = Double(i) / 200
            d.rotation(SIMD3(spin, 0, 0), at: now)
            return d.acceleration(rest + SIMD3(0, 0, z), at: now)
        }
        let sensitive = TapDetector(sensitive: true)
        for d in [detector, sensitive] {
            let noise = (1...60).contains { i in sample(i, z: i == 2 ? 0.3 : 0.004 * sin(Double(i)), using: d) }
            check(d.ready && !noise, "ignore startup and small vibrations")
        }
        check(!sample(61, z: 0.03, using: detector) && sample(61, z: 0.03, using: sensitive),
              "more sensitive picks up lighter taps")
        for gyroFirst in [true, false] {
            let light = TapDetector(sensitive: false)
            for i in 1...60 { _ = sample(i, using: light) }
            let first = sample(61, z: gyroFirst ? 0 : 0.019, spin: gyroFirst ? 6 : 0, using: light)
            let second = sample(62, z: 0.019, spin: gyroFirst ? 0 : 6, using: light)
            check(!first && second, "light tap pairs motion reports with gyro first = \(gyroFirst)")
        }
        check(sample(62, z: -0.15, using: detector), "a short impulse triggers a tap")
        check(!(63...180).contains { sample($0, z: $0 == 68 ? 0.2 : 0, using: detector) },
              "rebound and vibration produce no extra taps")
        check(sample(181, z: 0.12, using: detector), "a later tap triggers again")
        check(!(182...310).contains { sample($0, z: $0 == 310 ? 0.3 : 0, spin: 25, using: detector) },
              "gyroscope suppresses impulses while moving the laptop")
        check(!sample(450, z: 0.4, using: detector), "stale samples reset the baseline")
        check(!detector.acceleration(rest, at: 3), "missing gyroscope updates suppress triggers")
    }

    static func checkHooks(_ client: Activity.Client, name: String, cancel: String) throws {
        let root = URL(fileURLWithPath: "Marketplace")
        let market = "impatience-pro-local"
        let id = name + "@" + market
        check(client.commands(install: true, source: root) == [
            ["marketplace", "add", root.path], [client == .codex ? "add" : "install", id],
        ], client.rawValue + " installs from the bundled marketplace")
        check(client.commands(install: false, source: root) == [
            [client == .codex ? "remove" : "uninstall", id], ["marketplace", "remove", market],
        ], client.rawValue + " removes its own plugin and marketplace")
        let marketPath = client == .codex ? ".agents/plugins/marketplace.json" : ".claude-plugin/marketplace.json"
        let marketData = try Data(contentsOf: root.appendingPathComponent(marketPath))
        let manifest = try JSONSerialization.jsonObject(with: marketData) as! [String: Any]
        let entry = (manifest["plugins"] as! [[String: Any]])[0]
        let source = entry["source"] as? String ?? (entry["source"] as? [String: String])?["path"]
        check(manifest["name"] as? String == market && entry["name"] as? String == name
              && source == "./plugins/" + name, client.rawValue + " marketplace matches the installer")
        let receiver = Activity()
        var received = [String]()
        receiver.observe { received.append($0) }
        let hooksPath = root.appendingPathComponent("plugins/\(name)/hooks/hooks.json")
        let input = try Data(contentsOf: hooksPath)
        let object = try JSONSerialization.jsonObject(with: input) as! [String: Any]
        let hooks = object["hooks"] as! [String: [[String: [[String: Any]]]]]
        for (hook, signal) in [
            ("UserPromptSubmit", "start"), ("Stop", "finish"), (cancel, "cancel"),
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
                client.rawValue + " " + hook + " delivers a local signal with no output")
        }
        withExtendedLifetime(receiver) {}
    }
}
