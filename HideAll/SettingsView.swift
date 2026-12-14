import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @ObservedObject private var prefs = Preferences.shared
    @StateObject private var updates = UpdateStore()
    @State private var loginStatus: SMAppService.Status = SMAppService.mainApp.status
    @State private var loginError = false

    var body: some View {
        Form {
            Section(L("settings.section.shortcut")) {
                ShortcutRecorder(shortcut: $prefs.shortcut)

                Button(L("settings.shortcut.restore")) {
                    prefs.shortcut = Shortcut.defaultHotKey
                }
                .disabled(prefs.shortcut == Shortcut.defaultHotKey)
            }

            Section(L("settings.section.icon")) {
                Picker(L("settings.icon.label"), selection: $prefs.menuBarIcon) {
                    ForEach(MenuBarIconStyle.allCases) { style in
                        Label(L(style.titleKey), systemImage: style.symbolName)
                            .tag(style)
                    }
                }
            }

            Section(L("settings.section.hotCorner")) {
                Toggle(L("settings.hotCorner.enable"), isOn: $prefs.hotCornerEnabled)

                Picker(L("settings.hotCorner.corner"), selection: $prefs.hotCornerPosition) {
                    ForEach(HotCornerPosition.allCases) { Text(L($0.titleKey)).tag($0) }
                }
                .disabled(!prefs.hotCornerEnabled)

                Picker(L("settings.hotCorner.holdKey"), selection: $prefs.hotCornerModifier) {
                    ForEach(HotCornerModifier.allCases) { Text(L($0.titleKey)).tag($0) }
                }
                .disabled(!prefs.hotCornerEnabled)
            }

            Section(L("settings.section.sound")) {
                Picker(L("settings.sound.label"), selection: $prefs.hideSound) {
                    ForEach(HideSound.allCases) { Text(L($0.titleKey)).tag($0) }
                }

                Button(L("settings.sound.preview")) {
                    SoundFeedback.play(prefs.hideSound)
                }
                .disabled(prefs.hideSound == .off)
            }

            Section(L("settings.section.startup")) {
                Toggle(L("settings.startup.openAtLogin"), isOn: launchAtLoginBinding)

                if loginStatus == .requiresApproval {
                    Text(L("settings.startup.requiresApproval"))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button(L("settings.startup.openLoginItems")) {
                        SMAppService.openSystemSettingsLoginItems()
                    }
                }

                if loginError {
                    Text(L("settings.startup.error"))
                        .foregroundStyle(.red)
                }
            }

            Section(L("settings.section.updates")) {
                Button(L("settings.updates.check")) {
                    updates.check()
                }
                .disabled(updates.status == .checking)

                updateStatusView
            }

            Section(L("settings.section.about")) {
                Text(LF("settings.about.version", AppInfo.version, AppInfo.build))
            }
        }
        .formStyle(.grouped)
        .onAppear {
            loginStatus = SMAppService.mainApp.status
        }
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { loginStatus == .enabled || loginStatus == .requiresApproval },
            set: { enable in
                do {
                    if enable {
                        try SMAppService.mainApp.register()
                    } else {
                        try SMAppService.mainApp.unregister()
                    }
                    loginError = false
                } catch {
                    loginError = true
                }
                loginStatus = SMAppService.mainApp.status
            }
        )
    }

    @ViewBuilder
    private var updateStatusView: some View {
        switch updates.status {
        case .idle:
            EmptyView()
        case .checking:
            Text(L("settings.updates.checking"))
                .foregroundStyle(.secondary)
        case .upToDate:
            Text(L("settings.updates.upToDate"))
                .foregroundStyle(.secondary)
        case .noReleases:
            Text(L("settings.updates.noReleases"))
                .foregroundStyle(.secondary)
        case .failed:
            Text(L("settings.updates.failed"))
                .foregroundStyle(.red)
        case let .available(version, page):
            Text(LF("settings.updates.available", version))
            Button(L("settings.updates.openPage")) {
                NSWorkspace.shared.open(page)
            }
        }
    }
}

/// Click the button, then press the new combination. Esc cancels.
struct ShortcutRecorder: View {
    @Binding var shortcut: Shortcut?
    @State private var isRecording = false
    @State private var monitor: Any?

    private var title: String {
        if isRecording { return L("settings.shortcut.recording") }
        return shortcut?.displayString ?? L("settings.shortcut.record")
    }

    var body: some View {
        LabeledContent(L("settings.shortcut.label")) {
            HStack {
                Button(title) {
                    if isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                }

                if shortcut != nil && !isRecording {
                    Button(L("settings.shortcut.clear")) {
                        shortcut = nil
                    }
                }
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func startRecording() {
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil   // swallow the key press while recording
        }
    }

    private func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
    }

    private func handle(_ event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            stopRecording()
            return
        }

        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.contains(.command) || flags.contains(.control) || flags.contains(.option) else {
            NSSound.beep()   // a global shortcut needs ⌘, ⌃ or ⌥
            return
        }

        let typed = event.charactersIgnoringModifiers?.uppercased() ?? ""
        let label = typed == " " ? L("key.space") : (typed.isEmpty ? "?" : typed)

        shortcut = Shortcut(
            keyCode: UInt32(event.keyCode),
            carbonModifiers: Shortcut.carbonModifiers(from: flags),
            keyLabel: label
        )
        stopRecording()
    }
}
