import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private let hotCorner = HotCornerMonitor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)   // menu bar app, no Dock icon
        setupStatusItem()

        HotKeyManager.shared.onTrigger = { WindowManager.hideAllWindows() }
        hotCorner.onTrigger = { WindowManager.hideAllWindows() }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(preferencesChanged(_:)),
            name: .hideAllPreferencesDidChange,
            object: nil
        )
        applyPreferences()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Status item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        item.button?.toolTip = L("app.tooltip")
        statusItem = item
    }

    @objc private func statusItemClicked(_ sender: Any?) {
        guard let button = statusItem?.button, let event = NSApp.currentEvent else { return }
        let isRightClick = event.type == .rightMouseUp || event.modifierFlags.contains(.control)

        if isRightClick {
            NSMenu.popUpContextMenu(makeMenu(), with: event, for: button)
        } else {
            WindowManager.hideAllWindows()
        }
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()

        let hideItem = NSMenuItem(title: L("menu.hideAll"), action: #selector(hideAllFromMenu), keyEquivalent: "")
        hideItem.target = self

        let settingsItem = NSMenuItem(title: L("menu.settings"), action: #selector(openSettings), keyEquivalent: "")
        settingsItem.target = self

        let quitItem = NSMenuItem(title: L("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        quitItem.target = NSApp

        menu.addItem(hideItem)
        menu.addItem(.separator())
        menu.addItem(settingsItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)
        return menu
    }

    // MARK: - Actions

    @objc private func hideAllFromMenu() {
        WindowManager.hideAllWindows()
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: SettingsView())
            hosting.sizingOptions = []   // keep the size set below instead of SwiftUI's ideal size

            let window = NSWindow(contentViewController: hosting)
            window.title = L("settings.title")
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.setContentSize(NSSize(width: 480, height: 660))
            window.contentMinSize = NSSize(width: 460, height: 520)
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    // MARK: - Preferences

    @objc private func preferencesChanged(_ notification: Notification) {
        applyPreferences()
    }

    private func applyPreferences() {
        let prefs = Preferences.shared
        statusItem?.button?.image = prefs.menuBarIcon.image
        HotKeyManager.shared.register(prefs.shortcut)

        if prefs.hotCornerEnabled {
            hotCorner.start()
        } else {
            hotCorner.stop()
        }
    }
}
