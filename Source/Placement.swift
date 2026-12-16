import AppKit

enum Visibility: Int {
    case always, focused
}

struct FrontApp {
    let bundleID: String
    let name: String
    let window: () -> CGRect?

    static func current() -> FrontApp? {
        guard let app = NSWorkspace.shared.frontmostApplication,
            let id = app.bundleIdentifier, id != Bundle.main.bundleIdentifier
        else { return nil }
        return FrontApp(bundleID: id, name: app.localizedName ?? id) { Placement.window(for: app) }
    }

    var supported: Bool {
        switch bundleID.lowercased() {
        case "com.openai.codex", "com.openai.chat", "com.openai.chatgpt",
            "com.anthropic.claudefordesktop", "com.anthropic.claude-code":
            return true
        default:
            return false
        }
    }
}

struct Placement {
    var horizontal: Double
    var vertical: Double

    // Screen coordinates have their origin at the lower left. Art has it at the upper left.
    func hitFrame(in host: CGRect, on screen: CGRect, scale: Double) -> CGRect {
        let w = Stage.hit.width * scale
        let h = Stage.hit.height * scale
        let x = host.minX + unit(horizontal) * max(0, host.width - w)
        let y = host.minY + unit(vertical) * max(0, host.height - h)
        let interactive = CGRect(x: x, y: y, width: w, height: h)
        let whole = stageFrame(for: interactive, scale: scale)
        // Keep the entire animation in the visible area, even after changing screens.
        let dx = max(screen.minX - whole.minX, min(0, screen.maxX - whole.maxX))
        let dy = max(screen.minY - whole.minY, min(0, screen.maxY - whole.maxY))
        return CGRect(x: (x + dx).rounded(), y: (y + dy).rounded(), width: w, height: h)
    }

    func stageFrame(for hit: CGRect, scale: Double) -> CGRect {
        let below = Stage.size.height - Stage.hit.maxY
        return CGRect(
            x: hit.minX - Stage.hit.minX * scale, y: hit.minY - below * scale,
            width: Stage.size.width * scale, height: Stage.size.height * scale)
    }

    mutating func drag(to origin: CGPoint, in host: CGRect, scale: Double) {
        horizontal = unit((origin.x - host.minX) / max(1, host.width - Stage.hit.width * scale))
        vertical = unit((origin.y - host.minY) / max(1, host.height - Stage.hit.height * scale))
    }

    static func window(for app: NSRunningApplication) -> CGRect? {
        guard let top = NSScreen.screens.first?.frame.maxY,
            let rows = CGWindowListCopyWindowInfo(
                [.optionOnScreenOnly, .excludeDesktopElements],
                kCGNullWindowID) as? [[String: Any]]
        else { return nil }
        return window(in: rows, pid: app.processIdentifier, top: top)
    }

    static func window(in rows: [[String: Any]], pid: pid_t, top: CGFloat) -> CGRect? {
        for row in rows {
            guard row[kCGWindowOwnerPID as String] as? Int32 == pid,
                row[kCGWindowLayer as String] as? Int == 0,
                (row[kCGWindowAlpha as String] as? CGFloat ?? 1) > 0,
                let info = row[kCGWindowBounds as String] as? [String: Any],
                let box = CGRect(dictionaryRepresentation: info as CFDictionary),
                box.width >= 300, box.height >= 240
            else { continue }
            return CGRect(x: box.minX, y: top - box.maxY, width: box.width, height: box.height)
        }
        return nil
    }
}
