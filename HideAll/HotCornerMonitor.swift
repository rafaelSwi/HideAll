import AppKit

/// Fires `onTrigger` when the cursor enters the chosen screen corner,
/// optionally only while a modifier key is held. Mouse monitoring does not need Accessibility permission.
final class HotCornerMonitor {
    var onTrigger: (() -> Void)?

    private let zoneSize: CGFloat = 4          // size of the active corner, in points
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var isArmed = true                 // re-arms once the cursor leaves the corner

    func start() {
        guard globalMonitor == nil else { return }
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged]

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] _ in
            self?.evaluate()
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            self?.evaluate()
            return event
        }
    }

    func stop() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        globalMonitor = nil
        localMonitor = nil
        isArmed = true
    }

    private func evaluate() {
        let prefs = Preferences.shared
        let mouse = NSEvent.mouseLocation

        let inCorner = NSScreen.screens.contains { screen in
            cornerZone(on: screen, position: prefs.hotCornerPosition).contains(mouse)
        }

        guard inCorner else {
            isArmed = true
            return
        }

        let modifierHeld = prefs.hotCornerModifier.flags.map { NSEvent.modifierFlags.contains($0) } ?? true
        if isArmed && modifierHeld {
            isArmed = false
            onTrigger?()
        }
    }

    private func cornerZone(on screen: NSScreen, position: HotCornerPosition) -> CGRect {
        let f = screen.frame
        let s = zoneSize

        switch position {
        case .topLeft:
            return CGRect(x: f.minX, y: f.maxY - s, width: s, height: s)
        case .topRight:
            return CGRect(x: f.maxX - s, y: f.maxY - s, width: s, height: s)
        case .bottomLeft:
            return CGRect(x: f.minX, y: f.minY, width: s, height: s)
        case .bottomRight:
            return CGRect(x: f.maxX - s, y: f.minY, width: s, height: s)
        }
    }
}
