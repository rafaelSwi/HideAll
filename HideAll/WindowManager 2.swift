import AppKit

enum WindowManager {
    /// Hides every other regular app (the same as pressing ⌘H in each one),
    /// closes HideAll's own visible windows, and plays the feedback sound.
    static func hideAllWindows() {
        let ownBundleID = Bundle.main.bundleIdentifier

        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular && app.bundleIdentifier != ownBundleID {
            app.hide()
        }

        for window in NSApp.windows where window.isVisible && window.level == .normal {
            window.orderOut(nil)
        }

        SoundFeedback.play(Preferences.shared.hideSound)
    }
}
