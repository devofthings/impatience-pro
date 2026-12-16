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
        add(menu, "Whip", #selector(performAction(_:)), symbol: "bolt.fill")
        add(menu, "Cheer", #selector(performAction(_:)), tag: 1, symbol: "sparkles")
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
        add(menu, "Show in all apps", #selector(toggle(_:)), tag: 3, check: defaults.bool(forKey: "allApps"))
        add(menu, "Reset position", #selector(resetPosition))
        add(menu, "Codex activity…", #selector(connect))
        menu.addItem(.separator())
        add(menu, touch.isVisible ? "Hide robot" : "Show robot", #selector(showHide))
        add(menu, "Quit Impatience Pro", #selector(quit))
    }

    @objc private func performAction(_ item: NSMenuItem) {
        defaults.set(false, forKey: "hidden")
        preview()
        tap(item.tag == 1 ? .cheer : .whip)
    }

    @objc private func choosePhrase(_ item: NSMenuItem) {
        defaults.set(item.tag, forKey: "phrase")
        motion.select(.cheer)
        defaults.set("cheer", forKey: "mode")
        paint()
    }

    @objc private func toggle(_ item: NSMenuItem) {
        let key = ["muted", "voice", "reduced", "allApps"][item.tag]
        defaults.set(!defaults.bool(forKey: key), forKey: key)
        if key == "muted" || key == "voice" { feedback.silence() }
        if key == "allApps" {
            defaults.set(false, forKey: "hidden")
            previewUntil = 0
            refresh()
        }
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
        preview()
    }

    @objc private func showHide() {
        let showing = touch.isVisible
        defaults.set(showing, forKey: "hidden")
        if showing { hide() } else { preview() }
    }

    @objc private func connect() { activity.settings() }
    @objc private func quit() { NSApplication.shared.terminate(nil) }
}
