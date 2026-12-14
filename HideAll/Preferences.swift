import AppKit
import Combine

extension Notification.Name {
    static let hideAllPreferencesDidChange = Notification.Name("HideAllPreferencesDidChange")
}

enum HotCornerPosition: String, CaseIterable, Identifiable {
    case topLeft, topRight, bottomLeft, bottomRight

    var id: String { rawValue }
    var titleKey: String { "corner.\(rawValue)" }
}

enum HotCornerModifier: String, CaseIterable, Identifiable {
    case noKey, shift, control, option, command

    var id: String { rawValue }
    var titleKey: String { "modifier.\(rawValue)" }

    /// The modifier that must be held, or nil when no key is required.
    var flags: NSEvent.ModifierFlags? {
        switch self {
        case .noKey: return nil
        case .shift: return .shift
        case .control: return .control
        case .option: return .option
        case .command: return .command
        }
    }
}

final class Preferences: ObservableObject {
    static let shared = Preferences()

    private enum Key {
        static let shortcut = "shortcut"
        static let hotCornerEnabled = "hotCornerEnabled"
        static let hotCornerPosition = "hotCornerPosition"
        static let hotCornerModifier = "hotCornerModifier"
        static let menuBarIcon = "menuBarIcon"
        static let hideSound = "hideSound"
    }

    private let defaults = UserDefaults.standard

    /// nil means no keyboard shortcut is assigned.
    @Published var shortcut: Shortcut? {
        didSet {
            // Empty data marks "explicitly cleared", so the default is not restored on next launch.
            let data = shortcut.flatMap { try? JSONEncoder().encode($0) } ?? Data()
            defaults.set(data, forKey: Key.shortcut)
            changed()
        }
    }

    @Published var hotCornerEnabled: Bool {
        didSet {
            defaults.set(hotCornerEnabled, forKey: Key.hotCornerEnabled)
            changed()
        }
    }

    @Published var hotCornerPosition: HotCornerPosition {
        didSet {
            defaults.set(hotCornerPosition.rawValue, forKey: Key.hotCornerPosition)
            changed()
        }
    }

    @Published var hotCornerModifier: HotCornerModifier {
        didSet {
            defaults.set(hotCornerModifier.rawValue, forKey: Key.hotCornerModifier)
            changed()
        }
    }

    @Published var menuBarIcon: MenuBarIconStyle {
        didSet {
            defaults.set(menuBarIcon.rawValue, forKey: Key.menuBarIcon)
            changed()
        }
    }

    @Published var hideSound: HideSound {
        didSet {
            defaults.set(hideSound.rawValue, forKey: Key.hideSound)
            changed()
        }
    }

    private init() {
        if let data = defaults.data(forKey: Key.shortcut) {
            if data.isEmpty {
                shortcut = nil
            } else {
                shortcut = try? JSONDecoder().decode(Shortcut.self, from: data)
            }
        } else {
            shortcut = Shortcut.defaultHotKey
        }

        hotCornerEnabled = defaults.bool(forKey: Key.hotCornerEnabled)
        hotCornerPosition = HotCornerPosition(rawValue: defaults.string(forKey: Key.hotCornerPosition) ?? "") ?? .bottomRight
        hotCornerModifier = HotCornerModifier(rawValue: defaults.string(forKey: Key.hotCornerModifier) ?? "") ?? .noKey
        menuBarIcon = MenuBarIconStyle(rawValue: defaults.string(forKey: Key.menuBarIcon) ?? "") ?? .eyeSlash
        hideSound = HideSound(rawValue: defaults.string(forKey: Key.hideSound) ?? "") ?? .off
    }

    private func changed() {
        NotificationCenter.default.post(name: .hideAllPreferencesDidChange, object: nil)
    }
}
