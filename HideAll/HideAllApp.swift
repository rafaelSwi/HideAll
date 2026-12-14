import SwiftUI

@main
struct HideAllApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // No main window: the status item and Settings window are managed by AppDelegate.
        Settings { EmptyView() }
    }
}
