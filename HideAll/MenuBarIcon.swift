import AppKit

/// Icons offered for the menu bar. They are SF Symbols, which are template images,
/// so macOS tints them correctly for light and dark menu bars.
enum MenuBarIconStyle: String, CaseIterable, Identifiable {
    case eyeSlash, square, squareFill, circle, rectangle, window, moon

    var id: String { rawValue }

    var titleKey: String { "icon.\(rawValue)" }

    var symbolName: String {
        switch self {
        case .eyeSlash: return "eye.slash"
        case .square: return "square"
        case .squareFill: return "square.fill"
        case .circle: return "circle"
        case .rectangle: return "rectangle"
        case .window: return "macwindow"
        case .moon: return "moon.fill"
        }
    }

    var image: NSImage? {
        let description = L("app.tooltip")
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: description)
            ?? NSImage(systemSymbolName: "eye.slash", accessibilityDescription: description)
        image?.isTemplate = true
        return image
    }
}
