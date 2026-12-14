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
        item.button?.image = NSImage(systemSymbolName: "eye.slash", accessibilityDescription: "HideAll")
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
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

        let hideItem = NSMenuItem(title: "Hide All Windows", action: #selector(hideAllFromMenu), keyEquivalent: "")
        hideItem.target = self

        let settingsItem = NSMenuItem(title: "Settings", action: #selector(openSettings), keyEquivalent: "")
        settingsItem.target = self

        let quitItem = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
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
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            window.title = "HideAll Settings"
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
        HotKeyManager.shared.register(prefs.shortcut)

        if prefs.hotCornerEnabled {
            hotCorner.start()
        } else {
            hotCorner.stop()
        }
    }
}
