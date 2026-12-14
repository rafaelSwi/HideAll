import SwiftUI
import Carbon.HIToolbox

struct SettingsView: View {
    @ObservedObject private var prefs = Preferences.shared

    var body: some View {
        Form {
            Section("Keyboard Shortcut") {
                ShortcutRecorder(shortcut: $prefs.shortcut)
            }

            Section("Hot Corner") {
                Toggle("Enable hot corner", isOn: $prefs.hotCornerEnabled)

                Picker("Corner", selection: $prefs.hotCornerPosition) {
                    ForEach(HotCornerPosition.allCases) { Text($0.title).tag($0) }
                }
                .disabled(!prefs.hotCornerEnabled)

                Picker("Hold key", selection: $prefs.hotCornerModifier) {
                    ForEach(HotCornerModifier.allCases) { Text($0.title).tag($0) }
                }
                .disabled(!prefs.hotCornerEnabled)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .padding()
    }
}

/// Click the button, then press the desired combination. Esc cancels.
struct ShortcutRecorder: View {
    @Binding var shortcut: Shortcut?
    @State private var isRecording = false
    @State private var monitor: Any?

    private var title: String {
        if isRecording { return "Press a shortcut…" }
        return shortcut?.displayString ?? "Record…"
    }

    var body: some View {
        LabeledContent("Global shortcut") {
            HStack {
                Button(title) {
                    if isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                }

                if shortcut != nil && !isRecording {
                    Button("Clear") { shortcut = nil }
                }
            }
        }
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil // swallow the key press while recording
        }
    }

    private func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
        // Re-apply preferences, which re-registers the global hotkey.
        NotificationCenter.default.post(name: .hideAllPreferencesDidChange, object: nil)
    }

    private func handle(_ event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            stopRecording()
            return
        }

        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.contains(.command) || flags.contains(.control) || flags.contains(.option) else {
            NSSound.beep() // a global shortcut needs ⌘, ⌃ or ⌥
            return
        }

        let typed = event.charactersIgnoringModifiers?.uppercased() ?? ""
        let label = typed == " " ? "Space" : (typed.isEmpty ? "?" : typed)

        shortcut = Shortcut(
            keyCode: UInt32(event.keyCode),
            carbonModifiers: Shortcut.carbonModifiers(from: flags),
            keyLabel: label
        )
        stopRecording()
    }
}
