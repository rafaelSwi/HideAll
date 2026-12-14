import AppKit

/// Short macOS system sounds used as feedback after windows are hidden.
enum HideSound: String, CaseIterable, Identifiable {
    case off, pop, tink, ping, bottle, morse

    var id: String { rawValue }

    var titleKey: String { "sound.\(rawValue)" }

    /// Name of a file in /System/Library/Sounds, or nil when sound is off.
    var systemSoundName: String? {
        switch self {
        case .off: return nil
        case .pop: return "Pop"
        case .tink: return "Tink"
        case .ping: return "Ping"
        case .bottle: return "Bottle"
        case .morse: return "Morse"
        }
    }
}

enum SoundFeedback {
    private static var current: NSSound?

    static func play(_ sound: HideSound) {
        guard let name = sound.systemSoundName, let nsSound = NSSound(named: name) else { return }
        current?.stop()
        current = nsSound   // keep a reference so the sound is not released during playback
        nsSound.play()
    }
}
