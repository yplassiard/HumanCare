import SwiftUI
import Combine

/// Manages app themes for accessibility and visual preferences
@MainActor
final class ThemeManager: ObservableObject {

    // MARK: - Published Properties

    @Published var currentTheme: Theme {
        didSet {
            saveThemePreference()
        }
    }

    @Published var fontSize: FontSizeLevel {
        didSet {
            saveFontSizePreference()
        }
    }

    @Published var fontWeight: FontWeightLevel {
        didSet {
            saveFontWeightPreference()
        }
    }

    @Published var customThemes: [Theme] = []

    // MARK: - Built-in Themes

    static let builtInThemes: [Theme] = [
        .light,
        .dark,
        .highContrastLight,
        .highContrastDark,
        .sepia
    ]

    // MARK: - Initialization

    init() {
        // Load saved preferences or use defaults
        if let savedThemeID = UserDefaults.standard.string(forKey: "selectedThemeID"),
           let theme = Self.builtInThemes.first(where: { $0.id == savedThemeID }) {
            self.currentTheme = theme
        } else {
            self.currentTheme = .light
        }

        self.fontSize = FontSizeLevel(rawValue: UserDefaults.standard.integer(forKey: "fontSize")) ?? .medium
        self.fontWeight = FontWeightLevel(rawValue: UserDefaults.standard.integer(forKey: "fontWeight")) ?? .regular

        loadCustomThemes()
    }

    // MARK: - Theme Management

    func selectTheme(_ theme: Theme) {
        currentTheme = theme
    }

    func addCustomTheme(_ theme: Theme) {
        customThemes.append(theme)
        saveCustomThemes()
    }

    func removeCustomTheme(_ theme: Theme) {
        customThemes.removeAll { $0.id == theme.id }
        saveCustomThemes()

        // If current theme was deleted, switch to light
        if currentTheme.id == theme.id {
            currentTheme = .light
        }
    }

    // MARK: - Persistence

    private func saveThemePreference() {
        UserDefaults.standard.set(currentTheme.id, forKey: "selectedThemeID")
    }

    private func saveFontSizePreference() {
        UserDefaults.standard.set(fontSize.rawValue, forKey: "fontSize")
    }

    private func saveFontWeightPreference() {
        UserDefaults.standard.set(fontWeight.rawValue, forKey: "fontWeight")
    }

    private func loadCustomThemes() {
        guard let data = UserDefaults.standard.data(forKey: "customThemes"),
              let themes = try? JSONDecoder().decode([Theme].self, from: data) else {
            return
        }
        customThemes = themes
    }

    private func saveCustomThemes() {
        guard let data = try? JSONEncoder().encode(customThemes) else { return }
        UserDefaults.standard.set(data, forKey: "customThemes")
    }
}

/// App color theme
struct Theme: Identifiable, Codable, Equatable, Hashable {
    let id: String
    let name: String
    let isBuiltIn: Bool

    // Colors stored as hex strings for Codable
    let backgroundHex: String
    let secondaryBackgroundHex: String
    let primaryTextHex: String
    let secondaryTextHex: String
    let accentHex: String
    let borderHex: String
    let focusHex: String

    let borderWidth: CGFloat

    // MARK: - Color Accessors

    var background: Color { Color(hex: backgroundHex) }
    var secondaryBackground: Color { Color(hex: secondaryBackgroundHex) }
    var primaryText: Color { Color(hex: primaryTextHex) }
    var secondaryText: Color { Color(hex: secondaryTextHex) }
    var accent: Color { Color(hex: accentHex) }
    var border: Color { Color(hex: borderHex) }
    var focusColor: Color { Color(hex: focusHex) }

    // MARK: - Built-in Themes

    static let light = Theme(
        id: "light",
        name: "Clair",
        isBuiltIn: true,
        backgroundHex: "#FFFFFF",
        secondaryBackgroundHex: "#F5F5F5",
        primaryTextHex: "#1A1A1A",
        secondaryTextHex: "#8E8E93",
        accentHex: "#007AFF",
        borderHex: "#E5E5E5",
        focusHex: "#007AFF",
        borderWidth: 1
    )

    static let dark = Theme(
        id: "dark",
        name: "Sombre",
        isBuiltIn: true,
        backgroundHex: "#1C1C1E",
        secondaryBackgroundHex: "#2C2C2E",
        primaryTextHex: "#FFFFFF",
        secondaryTextHex: "#8E8E93",
        accentHex: "#0A84FF",
        borderHex: "#3A3A3C",
        focusHex: "#0A84FF",
        borderWidth: 1
    )

    static let highContrastLight = Theme(
        id: "high_contrast_light",
        name: "Contraste élevé (clair)",
        isBuiltIn: true,
        backgroundHex: "#FFFFFF",
        secondaryBackgroundHex: "#F0F0F0",
        primaryTextHex: "#000000",
        secondaryTextHex: "#333333",
        accentHex: "#0000CC",
        borderHex: "#000000",
        focusHex: "#0000FF",
        borderWidth: 2
    )

    static let highContrastDark = Theme(
        id: "high_contrast_dark",
        name: "Contraste élevé (sombre)",
        isBuiltIn: true,
        backgroundHex: "#000000",
        secondaryBackgroundHex: "#1A1A1A",
        primaryTextHex: "#FFFFFF",
        secondaryTextHex: "#CCCCCC",
        accentHex: "#00FFFF",
        borderHex: "#FFFFFF",
        focusHex: "#FFFF00",
        borderWidth: 2
    )

    static let sepia = Theme(
        id: "sepia",
        name: "Sépia",
        isBuiltIn: true,
        backgroundHex: "#FBF0D9",
        secondaryBackgroundHex: "#F5E6C8",
        primaryTextHex: "#5B4636",
        secondaryTextHex: "#8B7355",
        accentHex: "#8B4513",
        borderHex: "#D4C4A8",
        focusHex: "#8B4513",
        borderWidth: 1
    )
}

/// Font size levels
enum FontSizeLevel: Int, CaseIterable {
    case small = 0
    case medium = 1
    case large = 2
    case extraLarge = 3

    var displayName: String {
        switch self {
        case .small: return "Petit"
        case .medium: return "Moyen"
        case .large: return "Grand"
        case .extraLarge: return "Très grand"
        }
    }

    var bodySize: CGFloat {
        switch self {
        case .small: return 12
        case .medium: return 14
        case .large: return 18
        case .extraLarge: return 24
        }
    }

    var headlineSize: CGFloat {
        switch self {
        case .small: return 14
        case .medium: return 17
        case .large: return 22
        case .extraLarge: return 30
        }
    }

    var titleSize: CGFloat {
        switch self {
        case .small: return 18
        case .medium: return 22
        case .large: return 28
        case .extraLarge: return 38
        }
    }

    var captionSize: CGFloat {
        switch self {
        case .small: return 10
        case .medium: return 12
        case .large: return 15
        case .extraLarge: return 20
        }
    }
}

/// Font weight levels
enum FontWeightLevel: Int, CaseIterable {
    case regular = 0
    case medium = 1
    case semibold = 2
    case bold = 3

    var displayName: String {
        switch self {
        case .regular: return "Normal"
        case .medium: return "Moyen"
        case .semibold: return "Semi-gras"
        case .bold: return "Gras"
        }
    }

    var weight: Font.Weight {
        switch self {
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        }
    }
}

// MARK: - Environment Key

private struct ThemeKey: EnvironmentKey {
    static let defaultValue: Theme = .light
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
