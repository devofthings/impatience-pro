import AppKit

final class Companion: NSObject, NSApplicationDelegate {
    let defaults: UserDefaults
    let frontmost: () -> FrontApp?
    let pad = Pad(frame: .zero)
    let art = Picture(frame: .zero)
    let touch = FloatingPanel(interactive: true)
    let overlay = FloatingPanel(interactive: false)
    let activity = Activity()
    let feedback = Feedback()
    private var macTaps: MacTaps?
    private(set) var tapsUnavailable = false
    var motion: Motion
    var placement: Placement
    var host = CGRect.zero
    var screen = CGRect.zero
    var status: NSStatusItem?
    var nextFrame: Timer?
    var follow: Timer?
    var now: Double { ProcessInfo.processInfo.systemUptime }
    var scale: Double { defaults.double(forKey: "size") }
    var favorite: Cheer? { Cheer(rawValue: defaults.integer(forKey: "phrase")) }
    var macTapAction: MacTapAction { MacTapAction(rawValue: defaults.integer(forKey: "macTaps")) ?? .off }
    var visibility: Visibility { defaults.bool(forKey: "allApps") ? .always : .focused }
    var extraApps: [String] { defaults.stringArray(forKey: "extraApps") ?? [] }

    init(defaults: UserDefaults = .standard, frontmost: @escaping () -> FrontApp? = FrontApp.current) {
        self.defaults = defaults
        self.frontmost = frontmost
        defaults.register(defaults: [
            "size": 1.0, "x": 0.92, "y": 0.25, "phrase": -1, "voice": true, "volume": 0.62,
        ])
        placement = Placement(horizontal: defaults.double(forKey: "x"), vertical: defaults.double(forKey: "y"))
        motion = Motion(
            mode: Mode(rawValue: defaults.string(forKey: "mode") ?? "") ?? .whip,
            best: defaults.integer(forKey: "best"))
        super.init()
        touch.contentView = pad
        overlay.contentView = art
        pad.onTap = { [weak self] mode in self?.tap(mode) }
        pad.onHover = { [weak self] in
            guard let self else { return }
            self.paint()
            if self.pad.hover { self.prepareSound() }
        }
        pad.onMove = { [weak self] origin, finished in
            guard let self else { return }
            self.placement.drag(to: origin, in: self.host, scale: self.scale)
            self.layout()
            if finished {
                self.savePosition()
                self.refresh()
            }
        }
        pad.onMenu = { [weak self] event, view in
            guard let self else { return }
            NSMenu.popUpContextMenu(self.makeMenu(), with: event, for: view)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image =
            NSImage(systemSymbolName: "bolt.bubble.fill", accessibilityDescription: "Impatience Pro")
            ?? NSImage(systemSymbolName: "bolt.fill", accessibilityDescription: "Impatience Pro")
        item.button?.toolTip = "Impatience Pro"
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        status = item
        activity.observe { [weak self] event in
            guard let self else { return }
            self.motion.activity(event, at: self.now)
            self.paint()
        }
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(hide), name: NSWorkspace.willSleepNotification, object: nil)
        for event in [
            NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification,
            NSWorkspace.didWakeNotification,
        ] {
            nc.addObserver(self, selector: #selector(refresh), name: event, object: nil)
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(refresh),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        defaults.set(false, forKey: "hidden")
        refresh()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        defaults.set(false, forKey: "hidden")
        refresh()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        macTaps = nil
        follow?.invalidate()
        nextFrame?.invalidate()
        feedback.silence()
    }

    @objc func refresh() {
        guard !pad.dragging else { return }
        if defaults.bool(forKey: "hidden") { return hide() }
        let bounds: CGRect?
        switch visibility {
        case .always:
            stopFollowing()
            bounds = nil
        case .focused:
            guard let app = frontmost(), app.supported || extraApps.contains(app.bundleID) else {
                return hide()
            }
            // Restoring a minimized window need not reactivate its app.
            if follow == nil {
                follow = Timer.scheduledTimer(withTimeInterval: 0.65, repeats: true) { [weak self] _ in
                    self?.refresh()
                }
                follow?.tolerance = 0.15
            }
            guard let frame = app.window() else { return hidePanels() }
            bounds = frame
        }
        let displays = NSScreen.screens
        guard let fallback = NSScreen.main ?? displays.first else { return hidePanels() }
        let display: NSScreen
        if let bounds {
            display =
                displays.max { a, b in
                    let l = a.visibleFrame.intersection(bounds)
                    let r = b.visibleFrame.intersection(bounds)
                    return l.width * l.height < r.width * r.height
                } ?? fallback
        } else {
            display = fallback
        }
        screen = display.visibleFrame
        host = bounds?.intersection(screen) ?? screen
        guard !host.isEmpty, host.width >= 220, host.height >= 210 else { return hidePanels() }
        layout()
        if !touch.isVisible || !overlay.isVisible {
            touch.orderFrontRegardless()
            overlay.orderFrontRegardless()
            paint()
            prepareSound()
            updateMacTaps()
        }
    }

    func prepareSound() {
        if !defaults.bool(forKey: "muted") && defaults.float(forKey: "volume") > 0 {
            feedback.prepare(at: now)
        }
    }

    @objc func hide() {
        stopFollowing()
        hidePanels()
    }

    private func stopFollowing() {
        follow?.invalidate()
        follow = nil
    }

    private func hidePanels() {
        macTaps = nil
        guard touch.isVisible || overlay.isVisible else { return }
        touch.orderOut(nil)
        overlay.orderOut(nil)
        pad.hover = false
        nextFrame?.invalidate()
        feedback.silence()
    }

    func updateMacTaps() {
        macTaps = nil
        tapsUnavailable = false
        guard macTapAction != .off, touch.isVisible, overlay.isVisible else { return }
        macTaps = MacTaps(
            sensitive: defaults.bool(forKey: "sensitiveTaps"),
            onTap: { [weak self] in self?.macTapped() },
            unavailable: { [weak self] in self?.disableMacTaps() })
        if macTaps == nil { disableMacTaps() }
    }

    private func disableMacTaps() {
        macTaps = nil
        tapsUnavailable = true
        defaults.set(MacTapAction.off.rawValue, forKey: "macTaps")
    }

    func macTapped() {
        guard touch.isVisible, overlay.isVisible, !pad.dragging, now - motion.lastTap > 0.3 else { return }
        switch macTapAction {
        case .off: return
        case .repeatSelection: tap(nil)
        case .whip: tap(.whip)
        case .cheer: tap(.cheer)
        }
    }

    func layout() {
        let hit = placement.hitFrame(in: host, on: screen, scale: scale)
        let frame = placement.stageFrame(for: hit, scale: scale)
        if hit != touch.frame { touch.setFrame(hit, display: true) }
        if frame != overlay.frame { overlay.setFrame(frame, display: true) }
    }

    func savePosition() {
        defaults.set(placement.horizontal, forKey: "x")
        defaults.set(placement.vertical, forKey: "y")
    }

    func paint() {
        nextFrame?.invalidate()
        guard overlay.isVisible else { return }
        let reduced =
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || defaults.bool(forKey: "reduced")
        art.pose = motion.frame(at: now, reduced: reduced, hover: pad.hover)
        art.needsDisplay = true
        let delay = art.pose.frameDelay
        let tick = Timer(timeInterval: delay, repeats: false) { [weak self] _ in self?.paint() }
        tick.tolerance = min(0.02, 0.06 * delay)
        RunLoop.main.add(tick, forMode: .common)
        nextFrame = tick
    }

    func tap(_ mode: Mode?) {
        if let mode, motion.mode != mode {
            feedback.silence()
            motion.select(mode)
            defaults.set(mode.rawValue, forKey: "mode")
        }
        motion.tap(at: now, favorite: favorite)
        if motion.best > defaults.integer(forKey: "best") { defaults.set(motion.best, forKey: "best") }
        pad.setAccessibilityLabel(motion.mode == .whip ? "Whip the robot" : "Cheer for the robot")
        paint()
        if !defaults.bool(forKey: "muted") {
            feedback.play(
                motion, volume: defaults.float(forKey: "volume"), voice: defaults.bool(forKey: "voice"))
        }
    }
}

#if !TESTS
    @main
    struct ImpatiencePro {
        static func main() {
            let app = NSApplication.shared
            app.setActivationPolicy(.accessory)
            let companion = Companion()
            app.delegate = companion
            withExtendedLifetime(companion) { app.run() }
        }
    }
#endif
