import AppKit

/// Hides every other regular app, the same as pressing ⌘H in each one.
///
/// macOS handles each hide request asynchronously. Some apps ignore the first request,
/// and focus can move to another app while hiding. So after each pass this checks which
/// apps are still visible and asks them to hide again, for a few short rounds, all from
/// a single trigger.
enum WindowManager {
    /// Maximum number of passes per trigger.
    private static let maxRounds = 5
    /// Delay between passes, in seconds.
    private static let roundInterval: TimeInterval = 0.15
    /// True while a hide run is in progress, so repeated triggers don't overlap.
    private static var isHiding = false

    /// Plays the feedback sound right away, then hides every other app.
    static func hideAllWindows() {
        guard !isHiding else { return }
        isHiding = true

        SoundFeedback.play(Preferences.shared.hideSound)
        closeOwnWindows()
        hideRound(1)
    }

    private static func hideRound(_ round: Int) {
        let stillVisible = visibleOtherApps()

        if stillVisible.isEmpty || round > maxRounds {
            finish()
            return
        }

        // Hide the frontmost app last, so focus isn't moved between apps while we work.
        let frontmostPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let frontmost = stillVisible.filter { $0.processIdentifier == frontmostPID }
        let others = stillVisible.filter { $0.processIdentifier != frontmostPID }

        for app in others + frontmost {
            app.hide()
        }

        // Check again shortly: apps that ignored the request get another one.
        DispatchQueue.main.asyncAfter(deadline: .now() + roundInterval) {
            hideRound(round + 1)
        }
    }

    /// Regular apps other than HideAll that still have their windows showing.
    private static func visibleOtherApps() -> [NSRunningApplication] {
        let ownBundleID = Bundle.main.bundleIdentifier

        return NSWorkspace.shared.runningApplications.filter { app in
            app.activationPolicy == .regular
                && !app.isTerminated
                && !app.isHidden
                && app.bundleIdentifier != ownBundleID
        }
    }

    /// Closes HideAll's own visible windows, such as Settings.
    private static func closeOwnWindows() {
        for window in NSApp.windows where window.isVisible && window.level == .normal {
            window.orderOut(nil)
        }
    }

    private static func finish() {
        isHiding = false
    }
}
