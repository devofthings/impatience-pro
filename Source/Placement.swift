import AppKit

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
        for row in rows {
            guard row[kCGWindowOwnerPID as String] as? Int32 == app.processIdentifier,
                row[kCGWindowLayer as String] as? Int == 0,
                let info = row[kCGWindowBounds as String] as? [String: Any],
                let box = CGRect(dictionaryRepresentation: info as CFDictionary),
                box.width >= 300, box.height >= 240
            else { continue }
            return CGRect(x: box.minX, y: top - box.maxY, width: box.width, height: box.height)
        }
        return nil
    }
}
