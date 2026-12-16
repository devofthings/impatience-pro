import AppKit

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(interactive: Bool) {
        super.init(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        isOpaque = false
        backgroundColor = .clear
        isMovable = false
        hasShadow = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
        ignoresMouseEvents = !interactive
        animationBehavior = .none
        isExcludedFromWindowsMenu = true
    }
}

final class Picture: NSView {
    override var isFlipped: Bool { true }
    var pose = Motion().frame(at: 0)
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.clear(bounds)
        c.scaleBy(x: bounds.width / Stage.size.width, y: bounds.height / Stage.size.height)
        Pen(c: c).scene(pose)
    }
}

final class Pad: NSView {
    var onTap: ((Mode?) -> Void)?
    var onHover: (() -> Void)?
    var onMove: ((CGPoint, Bool) -> Void)?
    var onMenu: ((NSEvent, NSView) -> Void)?
    var hover = false
    var dragging = false
    private var start: CGPoint?
    private var initialOrigin = CGPoint.zero
    private var button: Mode?
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        toolTip = "Click to repeat • Drag to move • Right-click for settings"
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("Impatience Pro")
        setAccessibilityHelp(
            "Press to repeat the selected action. Open the menu bar controls to choose Whip or Cheer.")
    }
    required init?(coder: NSCoder) { nil }

    override func accessibilityPerformPress() -> Bool {
        onTap?(nil)
        return true
    }

    // Only the robot and its buttons intercept clicks. The large effects panel is click-through.
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.clear(bounds)
        let scale = bounds.width / Stage.hit.width
        c.scaleBy(x: scale, y: scale)
        c.translateBy(x: -Stage.hit.minX, y: -Stage.hit.minY)
        c.setFillColor(NSColor(white: 0.5, alpha: 0.012).cgColor)
        c.fill(Stage.body)
        c.fill(Stage.controls)
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for item in trackingAreas { removeTrackingArea(item) }
        addTrackingArea(
            NSTrackingArea(
                rect: bounds, options: [.activeAlways, .mouseEnteredAndExited],
                owner: self, userInfo: nil))
    }
    override func mouseEntered(with event: NSEvent) {
        hover = true
        onHover?()
    }
    override func mouseExited(with event: NSEvent) {
        hover = false
        onHover?()
    }

    private func local(_ event: NSEvent) -> CGPoint {
        let point = convert(event.locationInWindow, from: nil)
        let factor = Stage.hit.width / bounds.width
        return p(Stage.hit.minX + point.x * factor, Stage.hit.minY + point.y * factor)
    }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            rightMouseDown(with: event)
            return
        }
        guard let window else { return }
        let point = local(event)
        guard Stage.body.contains(point) || Stage.controls.contains(point) else { return }
        start = window.convertPoint(toScreen: event.locationInWindow)
        initialOrigin = window.frame.origin
        button = Stage.button(at: point)
    }
    override func mouseDragged(with event: NSEvent) {
        guard let start, let window else { return }
        let point = window.convertPoint(toScreen: event.locationInWindow)
        let dx = point.x - start.x
        let dy = point.y - start.y
        guard dragging || hypot(dx, dy) >= 4 else { return }
        dragging = true
        onMove?(p(initialOrigin.x + dx, initialOrigin.y + dy), false)
    }
    override func mouseUp(with event: NSEvent) {
        guard start != nil else { return }
        defer {
            start = nil
            dragging = false
        }
        if dragging, let origin = window?.frame.origin {
            dragging = false
            onMove?(origin, true)
        } else {
            let point = local(event)
            if let button, Stage.button(at: point) == button {
                onTap?(button)
            } else if button == nil && Stage.body.contains(point) {
                onTap?(nil)
            }
        }
    }
    override func rightMouseDown(with event: NSEvent) { onMenu?(event, self) }
}
