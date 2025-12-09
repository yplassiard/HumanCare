import SwiftUI
import Combine

/// Manages customizable keyboard shortcuts
@MainActor
final class ShortcutManager: ObservableObject {

    // MARK: - Published Properties

    @Published var shortcuts: [String: ShortcutBinding] = [:]
    @Published var profiles: [ShortcutProfile] = []
    @Published var activeProfileID: String = "default"

    // MARK: - Initialization

    init() {
        loadShortcuts()
        loadProfiles()
    }

    // MARK: - Shortcut Access

    func shortcut(for actionID: String) -> ShortcutBinding? {
        shortcuts[actionID]
    }

    func keyEquivalent(for actionID: String) -> KeyEquivalent? {
        guard let binding = shortcuts[actionID] else { return nil }
        return KeyEquivalent(Character(binding.key))
    }

    func modifiers(for actionID: String) -> EventModifiers {
        shortcuts[actionID]?.modifiers ?? []
    }

    // MARK: - Shortcut Management

    func updateShortcut(actionID: String, key: String, modifiers: EventModifiers) {
        // Check for conflicts
        if let conflict = findConflict(key: key, modifiers: modifiers, excluding: actionID) {
            // Remove conflicting shortcut
            shortcuts[conflict]?.key = ""
            shortcuts[conflict]?.modifiers = []
        }

        shortcuts[actionID] = ShortcutBinding(
            actionID: actionID,
            key: key,
            modifiers: modifiers,
            isCustom: true
        )

        saveShortcuts()
    }

    func resetShortcut(actionID: String) {
        if let defaultBinding = ShortcutBinding.defaults.first(where: { $0.actionID == actionID }) {
            shortcuts[actionID] = defaultBinding
            saveShortcuts()
        }
    }

    func resetAllShortcuts() {
        shortcuts = Dictionary(uniqueKeysWithValues: ShortcutBinding.defaults.map { ($0.actionID, $0) })
        saveShortcuts()
    }

    // MARK: - Conflict Detection

    func findConflict(key: String, modifiers: EventModifiers, excluding actionID: String) -> String? {
        for (id, binding) in shortcuts where id != actionID {
            if binding.key == key && binding.modifiers == modifiers {
                return id
            }
        }
        return nil
    }

    // MARK: - Profiles

    func saveCurrentAsProfile(name: String) {
        let profile = ShortcutProfile(
            id: UUID().uuidString,
            name: name,
            shortcuts: shortcuts
        )
        profiles.append(profile)
        saveProfiles()
    }

    func loadProfile(_ profile: ShortcutProfile) {
        shortcuts = profile.shortcuts
        activeProfileID = profile.id
        saveShortcuts()
    }

    func deleteProfile(_ profile: ShortcutProfile) {
        profiles.removeAll { $0.id == profile.id }
        saveProfiles()
    }

    func exportProfile(_ profile: ShortcutProfile) -> Data? {
        try? JSONEncoder().encode(profile)
    }

    func importProfile(from data: Data) throws -> ShortcutProfile {
        let profile = try JSONDecoder().decode(ShortcutProfile.self, from: data)
        profiles.append(profile)
        saveProfiles()
        return profile
    }

    // MARK: - Persistence

    private func loadShortcuts() {
        if let data = UserDefaults.standard.data(forKey: "shortcuts"),
           let saved = try? JSONDecoder().decode([String: ShortcutBinding].self, from: data) {
            shortcuts = saved
        } else {
            // Load defaults
            shortcuts = Dictionary(uniqueKeysWithValues: ShortcutBinding.defaults.map { ($0.actionID, $0) })
        }
    }

    private func saveShortcuts() {
        guard let data = try? JSONEncoder().encode(shortcuts) else { return }
        UserDefaults.standard.set(data, forKey: "shortcuts")
    }

    private func loadProfiles() {
        guard let data = UserDefaults.standard.data(forKey: "shortcutProfiles"),
              let saved = try? JSONDecoder().decode([ShortcutProfile].self, from: data) else {
            return
        }
        profiles = saved
    }

    private func saveProfiles() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        UserDefaults.standard.set(data, forKey: "shortcutProfiles")
    }
}

/// A keyboard shortcut binding
struct ShortcutBinding: Codable, Identifiable, Equatable {
    var id: String { actionID }

    let actionID: String
    var key: String
    var modifiers: EventModifiers
    var isCustom: Bool

    var displayString: String {
        var parts: [String] = []

        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.option) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }

        if !key.isEmpty {
            parts.append(key.uppercased())
        }

        return parts.joined()
    }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case actionID, key, modifiersRaw, isCustom
    }

    init(actionID: String, key: String, modifiers: EventModifiers, isCustom: Bool = false) {
        self.actionID = actionID
        self.key = key
        self.modifiers = modifiers
        self.isCustom = isCustom
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        actionID = try container.decode(String.self, forKey: .actionID)
        key = try container.decode(String.self, forKey: .key)
        let rawModifiers = try container.decode(Int.self, forKey: .modifiersRaw)
        modifiers = EventModifiers(rawValue: rawModifiers)
        isCustom = try container.decode(Bool.self, forKey: .isCustom)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(actionID, forKey: .actionID)
        try container.encode(key, forKey: .key)
        try container.encode(modifiers.rawValue, forKey: .modifiersRaw)
        try container.encode(isCustom, forKey: .isCustom)
    }
}

// MARK: - Default Shortcuts

extension ShortcutBinding {
    static let defaults: [ShortcutBinding] = [
        // Patient
        ShortcutBinding(actionID: "patient.new", key: "n", modifiers: .command),
        ShortcutBinding(actionID: "patient.edit", key: "e", modifiers: .command),
        ShortcutBinding(actionID: "patient.delete", key: "⌫", modifiers: .command),
        ShortcutBinding(actionID: "patient.next", key: "↓", modifiers: .command),
        ShortcutBinding(actionID: "patient.previous", key: "↑", modifiers: .command),

        // Navigation
        ShortcutBinding(actionID: "nav.patients", key: "1", modifiers: .command),
        ShortcutBinding(actionID: "nav.calendar", key: "2", modifiers: .command),
        ShortcutBinding(actionID: "nav.search", key: "3", modifiers: .command),
        ShortcutBinding(actionID: "nav.settings", key: "4", modifiers: .command),
        ShortcutBinding(actionID: "nav.sidebar", key: "\\", modifiers: .command),
        ShortcutBinding(actionID: "nav.inspector", key: "i", modifiers: [.command, .option]),
        ShortcutBinding(actionID: "nav.tab.next", key: "\t", modifiers: .control),
        ShortcutBinding(actionID: "nav.tab.previous", key: "\t", modifiers: [.control, .shift]),

        // Search
        ShortcutBinding(actionID: "search.global", key: "f", modifiers: .command),
        ShortcutBinding(actionID: "search.palette", key: "k", modifiers: .command),

        // Appointment
        ShortcutBinding(actionID: "appointment.new", key: "n", modifiers: [.command, .shift]),
        ShortcutBinding(actionID: "appointment.today", key: "t", modifiers: .command),

        // Edit
        ShortcutBinding(actionID: "edit.save", key: "s", modifiers: .command),
        ShortcutBinding(actionID: "edit.undo", key: "z", modifiers: .command),
        ShortcutBinding(actionID: "edit.redo", key: "z", modifiers: [.command, .shift]),

        // View
        ShortcutBinding(actionID: "view.zoom.in", key: "+", modifiers: .command),
        ShortcutBinding(actionID: "view.zoom.out", key: "-", modifiers: .command),
        ShortcutBinding(actionID: "view.zoom.reset", key: "0", modifiers: .command),

        // App
        ShortcutBinding(actionID: "app.preferences", key: ",", modifiers: .command),
        ShortcutBinding(actionID: "app.help", key: "?", modifiers: .command),
        ShortcutBinding(actionID: "app.close", key: "w", modifiers: .command),
    ]

    static let categories: [(name: String, actionIDs: [String])] = [
        ("Patient", ["patient.new", "patient.edit", "patient.delete", "patient.next", "patient.previous"]),
        ("Navigation", ["nav.patients", "nav.calendar", "nav.search", "nav.settings", "nav.sidebar", "nav.inspector", "nav.tab.next", "nav.tab.previous"]),
        ("Recherche", ["search.global", "search.palette"]),
        ("Rendez-vous", ["appointment.new", "appointment.today"]),
        ("Édition", ["edit.save", "edit.undo", "edit.redo"]),
        ("Affichage", ["view.zoom.in", "view.zoom.out", "view.zoom.reset"]),
        ("Application", ["app.preferences", "app.help", "app.close"]),
    ]

    static func displayName(for actionID: String) -> String {
        switch actionID {
        case "patient.new": return "Nouveau patient"
        case "patient.edit": return "Modifier patient"
        case "patient.delete": return "Supprimer patient"
        case "patient.next": return "Patient suivant"
        case "patient.previous": return "Patient précédent"
        case "nav.patients": return "Aller aux patients"
        case "nav.calendar": return "Aller au calendrier"
        case "nav.search": return "Aller à la recherche"
        case "nav.settings": return "Aller aux préférences"
        case "nav.sidebar": return "Barre latérale"
        case "nav.inspector": return "Inspecteur"
        case "nav.tab.next": return "Onglet suivant"
        case "nav.tab.previous": return "Onglet précédent"
        case "search.global": return "Recherche globale"
        case "search.palette": return "Palette de commandes"
        case "appointment.new": return "Nouveau rendez-vous"
        case "appointment.today": return "Aujourd'hui"
        case "edit.save": return "Sauvegarder"
        case "edit.undo": return "Annuler"
        case "edit.redo": return "Rétablir"
        case "view.zoom.in": return "Zoom avant"
        case "view.zoom.out": return "Zoom arrière"
        case "view.zoom.reset": return "Taille par défaut"
        case "app.preferences": return "Préférences"
        case "app.help": return "Aide"
        case "app.close": return "Fermer"
        default: return actionID
        }
    }
}

/// A saved shortcut profile
struct ShortcutProfile: Codable, Identifiable {
    let id: String
    let name: String
    let shortcuts: [String: ShortcutBinding]
    let createdAt: Date

    init(id: String, name: String, shortcuts: [String: ShortcutBinding]) {
        self.id = id
        self.name = name
        self.shortcuts = shortcuts
        self.createdAt = Date()
    }
}

// MARK: - EventModifiers Codable

extension EventModifiers: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(Int.self)
        self = EventModifiers(rawValue: rawValue)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
