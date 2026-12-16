import AppKit

extension Companion: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        populate(menu)
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu()
        populate(menu)
        return menu
    }

    private func populate(_ menu: NSMenu) {
        func add(
            _ parent: NSMenu, _ title: String, _ action: Selector?, tag: Int = 0,
            check: Bool = false, symbol: String? = nil
        ) {
            let item = parent.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = self
            item.tag = tag
            item.state = check ? .on : .off
            if let symbol { item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
        }
        func submenu(_ title: String) -> NSMenu {
            let nested = NSMenu(title: title)
            menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = nested
            return nested
        }
        add(menu, "Impatience Pro   ·   Best ×\(motion.best)", nil)
        let hidden = defaults.bool(forKey: "hidden")
        let waiting = !hidden && !touch.isVisible && visibility == .focused
        if waiting {
            add(menu, "Waiting for a supported window", nil)
        } else {
            add(menu, "Whip", #selector(performAction(_:)), symbol: "bolt.fill")
            add(menu, "Cheer", #selector(performAction(_:)), tag: 1, symbol: "sparkles")
        }
        let taps = submenu(tapsUnavailable ? "Mac taps (unavailable)" : "Mac taps")
        add(taps, tapsUnavailable ? "Motion sensors unavailable" : "Tap the palm rest gently", nil)
        for action in MacTapAction.allCases {
            add(taps, action.title, #selector(chooseMacTaps(_:)), tag: action.rawValue, check: macTapAction == action)
        }
        taps.addItem(.separator())
        add(taps, "More sensitive", #selector(toggleTapSensitivity),
            check: defaults.bool(forKey: "sensitiveTaps"))
        let visibilityMenu = submenu("Visibility")
        add(visibilityMenu, "Always visible", #selector(chooseVisibility(_:)),
            tag: Visibility.always.rawValue, check: visibility == .always)
        add(visibilityMenu, "Only when focused", #selector(chooseVisibility(_:)),
            tag: Visibility.focused.rawValue, check: visibility == .focused)
        visibilityMenu.addItem(.separator())
        add(visibilityMenu, "Follows Codex, ChatGPT and Claude", nil)
        if visibility == .focused, let app = frontmost(), !app.supported {
            add(visibilityMenu, "Also follow \(app.name)", #selector(toggleApp(_:)),
                check: extraApps.contains(app.bundleID))
            visibilityMenu.items.last?.representedObject = app.bundleID
            visibilityMenu.items.last?.toolTip = "Include all windows of this app, regardless of tab or content."
        }
        menu.addItem(.separator())
        let cheers = submenu("Cheer phrase")
        add(cheers, "Cycle through all five", #selector(choosePhrase(_:)), tag: -1, check: favorite == nil)
        cheers.addItem(.separator())
        let languages = ["Spanish", "German", "Arabic", "Italian", "Dutch"]
        for phrase in Cheer.allCases {
            add(
                cheers, phrase.title + "   ·   " + languages[phrase.rawValue], #selector(choosePhrase(_:)),
                tag: phrase.rawValue, check: favorite == phrase)
        }
        menu.addItem(.separator())
        add(menu, "Mute", #selector(toggle(_:)), tag: 0, check: defaults.bool(forKey: "muted"))
        let sound = submenu("Sound")
        add(sound, "Speak cheers", #selector(toggle(_:)), tag: 1, check: defaults.bool(forKey: "voice"))
        sound.addItem(.separator())
        for (i, title) in ["Soft", "Normal", "Loud"].enumerated() {
            let level = [30, 62, 95][i]
            add(
                sound, title, #selector(volume(_:)), tag: level,
                check: Int((defaults.double(forKey: "volume") * 100).rounded()) == level)
        }
        let sizes = submenu("Size")
        for (i, title) in ["Small", "Medium", "Large"].enumerated() {
            let percent = [75, 100, 125][i]
            add(sizes, title, #selector(resize(_:)), tag: percent, check: scale == Double(percent) / 100)
        }
        add(menu, "Reduce motion", #selector(toggle(_:)), tag: 2, check: defaults.bool(forKey: "reduced"))
        add(menu, "Reset position", #selector(resetPosition))
        add(menu, "Codex activity…", #selector(connectCodex))
        add(menu, "Claude Code activity…", #selector(connectClaude))
        menu.addItem(.separator())
        if !waiting { add(menu, hidden ? "Show robot" : "Hide robot", #selector(showHide)) }
        add(menu, "Quit Impatience Pro", #selector(quit))
    }

    @objc private func performAction(_ item: NSMenuItem) {
        defaults.set(false, forKey: "hidden")
        refresh()
        guard touch.isVisible else { return }
        tap(item.tag == 1 ? .cheer : .whip)
    }

    @objc private func chooseMacTaps(_ item: NSMenuItem) {
        guard let action = MacTapAction(rawValue: item.tag) else { return }
        defaults.set(action.rawValue, forKey: "macTaps")
        updateMacTaps()
    }

    @objc private func toggleTapSensitivity() {
        defaults.set(!defaults.bool(forKey: "sensitiveTaps"), forKey: "sensitiveTaps")
        if macTapAction != .off { updateMacTaps() }
    }

    @objc private func chooseVisibility(_ item: NSMenuItem) {
        guard let choice = Visibility(rawValue: item.tag) else { return }
        defaults.set(choice == .always, forKey: "allApps")
        defaults.set(false, forKey: "hidden")
        refresh()
    }

    @objc private func toggleApp(_ item: NSMenuItem) {
        guard let id = item.representedObject as? String else { return }
        var ids = Set(extraApps)
        if !ids.insert(id).inserted { ids.remove(id) }
        defaults.set(ids.sorted(), forKey: "extraApps")
        defaults.set(false, forKey: "hidden")
        refresh()
    }

    @objc private func choosePhrase(_ item: NSMenuItem) {
        defaults.set(item.tag, forKey: "phrase")
        if motion.mode != .cheer { feedback.silence() }
        motion.select(.cheer)
        defaults.set("cheer", forKey: "mode")
        paint()
    }

    @objc private func toggle(_ item: NSMenuItem) {
        let key = ["muted", "voice", "reduced"][item.tag]
        defaults.set(!defaults.bool(forKey: key), forKey: key)
        if key == "muted" || key == "voice" { feedback.silence() }
        paint()
    }

    @objc private func volume(_ item: NSMenuItem) {
        defaults.set(Double(item.tag) / 100, forKey: "volume")
        defaults.set(false, forKey: "muted")
    }

    @objc private func resize(_ item: NSMenuItem) {
        defaults.set(Double(item.tag) / 100, forKey: "size")
        refresh()
        paint()
    }

    @objc private func resetPosition() {
        placement = Placement(horizontal: 0.92, vertical: 0.25)
        savePosition()
        defaults.set(false, forKey: "hidden")
        refresh()
    }

    @objc private func showHide() {
        defaults.set(!defaults.bool(forKey: "hidden"), forKey: "hidden")
        refresh()
    }

    @objc private func connectCodex() { activity.settings(.codex) }
    @objc private func connectClaude() { activity.settings(.claude) }
    @objc private func quit() { NSApplication.shared.terminate(nil) }
}
