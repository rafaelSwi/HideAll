import AppIntents

/// Exposes "Hide All Windows" to the Shortcuts app and Siri.
struct HideAllWindowsIntent: AppIntent {
    static var title: LocalizedStringResource = "Hide All Windows"
    static var description = IntentDescription("Hides all open windows, like pressing Command-H in every app.")
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult {
        WindowManager.hideAllWindows()
        return .result()
    }
}

struct HideAllShortcuts: AppShortcutsProvider {
    @AppShortcutsBuilder
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: HideAllWindowsIntent(),
            phrases: ["Hide all windows with \(.applicationName)"],
            shortTitle: "Hide All Windows",
            systemImageName: "eye.slash"
        )
    }
}
