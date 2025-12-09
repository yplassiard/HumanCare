import SwiftUI

/// Main settings view
struct SettingsView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    @EnvironmentObject private var shortcutManager: ShortcutManager

    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("Général", systemImage: "gearshape")
                }

            AccessibilitySettingsView()
                .tabItem {
                    Label("Accessibilité", systemImage: "accessibility")
                }

            ShortcutSettingsView()
                .tabItem {
                    Label("Raccourcis", systemImage: "keyboard")
                }

            BackupSettingsView()
                .tabItem {
                    Label("Sauvegarde", systemImage: "externaldrive")
                }

            SecuritySettingsView()
                .tabItem {
                    Label("Sécurité", systemImage: "lock.shield")
                }
        }
        .frame(minWidth: 600, minHeight: 500)
        .navigationTitle("Préférences")
    }
}

// MARK: - General Settings

struct GeneralSettingsView: View {
    @AppStorage("autoSave") private var autoSave = true
    @AppStorage("showInactivePatients") private var showInactivePatients = false
    @AppStorage("defaultAppointmentDuration") private var defaultAppointmentDuration = 30
    @AppStorage("language") private var language = "fr"

    var body: some View {
        Form {
            Section {
                Toggle("Sauvegarde automatique", isOn: $autoSave)
                    .accessibilityLabel("Sauvegarde automatique")
                    .accessibilityHint("Active ou désactive la sauvegarde automatique des modifications")

                Toggle("Afficher les patients inactifs", isOn: $showInactivePatients)
                    .accessibilityLabel("Afficher les patients inactifs")
            } header: {
                Text("Général")
            }

            Section {
                Picker("Durée par défaut des rendez-vous", selection: $defaultAppointmentDuration) {
                    Text("15 minutes").tag(15)
                    Text("30 minutes").tag(30)
                    Text("45 minutes").tag(45)
                    Text("1 heure").tag(60)
                }
                .accessibilityLabel("Durée par défaut des rendez-vous")
            } header: {
                Text("Rendez-vous")
            }

            Section {
                Picker("Langue", selection: $language) {
                    Text("Français").tag("fr")
                    Text("English").tag("en")
                }
                .accessibilityLabel("Langue de l'application")
            } header: {
                Text("Langue")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Accessibility Settings

struct AccessibilitySettingsView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Form {
            Section {
                Picker("Thème", selection: $themeManager.currentTheme) {
                    ForEach(ThemeManager.builtInThemes, id: \.id) { theme in
                        Text(theme.name).tag(theme)
                    }

                    if !themeManager.customThemes.isEmpty {
                        Divider()
                        ForEach(themeManager.customThemes, id: \.id) { theme in
                            Text(theme.name).tag(theme)
                        }
                    }
                }
                .accessibilityLabel("Thème visuel")
                .accessibilityHint("Sélectionnez un thème pour l'interface")

                Button("Créer un thème personnalisé...") {
                    // Show theme editor
                }
                .accessibilityLabel("Créer un thème personnalisé")
            } header: {
                Text("Thème")
            } footer: {
                Text("Les thèmes à contraste élevé sont recommandés pour les utilisateurs malvoyants.")
            }

            Section {
                Picker("Taille du texte", selection: $themeManager.fontSize) {
                    ForEach(FontSizeLevel.allCases, id: \.self) { size in
                        Text(size.displayName).tag(size)
                    }
                }
                .accessibilityLabel("Taille du texte")

                Picker("Épaisseur du texte", selection: $themeManager.fontWeight) {
                    ForEach(FontWeightLevel.allCases, id: \.self) { weight in
                        Text(weight.displayName).tag(weight)
                    }
                }
                .accessibilityLabel("Épaisseur du texte")
            } header: {
                Text("Typographie")
            }

            Section {
                LabeledContent("Réduire les animations") {
                    Text(reduceMotion ? "Activé (système)" : "Désactivé (système)")
                        .foregroundColor(.secondary)
                }
                .accessibilityLabel("Réduire les animations: \(reduceMotion ? "activé" : "désactivé")")

                Text("Cette option est contrôlée dans les Préférences Système > Accessibilité.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("Mouvement")
            }

            Section {
                Text("HumanCare est entièrement compatible avec VoiceOver. Utilisez les gestes standard de VoiceOver pour naviguer dans l'application.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("VoiceOver")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Shortcut Settings

struct ShortcutSettingsView: View {
    @EnvironmentObject private var shortcutManager: ShortcutManager
    @State private var editingShortcut: String?
    @State private var showProfileSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Toolbar
            HStack {
                Button("Réinitialiser tout") {
                    shortcutManager.resetAllShortcuts()
                }
                .accessibilityLabel("Réinitialiser tous les raccourcis")

                Spacer()

                Button("Profils...") {
                    showProfileSheet = true
                }
                .accessibilityLabel("Gérer les profils de raccourcis")
            }
            .padding()

            Divider()

            // Shortcut list
            List {
                ForEach(ShortcutBinding.categories, id: \.name) { category in
                    Section(category.name) {
                        ForEach(category.actionIDs, id: \.self) { actionID in
                            ShortcutRowView(
                                actionID: actionID,
                                isEditing: editingShortcut == actionID,
                                onStartEditing: { editingShortcut = actionID },
                                onStopEditing: { editingShortcut = nil }
                            )
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showProfileSheet) {
            ShortcutProfilesView()
        }
    }
}

struct ShortcutRowView: View {
    let actionID: String
    let isEditing: Bool
    let onStartEditing: () -> Void
    let onStopEditing: () -> Void

    @EnvironmentObject private var shortcutManager: ShortcutManager
    @State private var recordedKey = ""
    @State private var recordedModifiers: EventModifiers = []

    var binding: ShortcutBinding? {
        shortcutManager.shortcut(for: actionID)
    }

    var body: some View {
        HStack {
            Text(ShortcutBinding.displayName(for: actionID))
                .accessibilityLabel("Raccourci: \(ShortcutBinding.displayName(for: actionID))")

            Spacer()

            if isEditing {
                Text("Appuyez sur le raccourci...")
                    .foregroundColor(.secondary)
                    .accessibilityLabel("En attente d'un nouveau raccourci")
            } else {
                Button {
                    onStartEditing()
                } label: {
                    Text(binding?.displayString ?? "Non défini")
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.2))
                        .cornerRadius(4)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Raccourci actuel: \(binding?.displayString ?? "non défini")")
                .accessibilityHint("Cliquez pour modifier")
            }

            if binding?.isCustom == true {
                Button {
                    shortcutManager.resetShortcut(actionID: actionID)
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Réinitialiser ce raccourci")
            }
        }
        .padding(.vertical, 4)
    }
}

struct ShortcutProfilesView: View {
    @EnvironmentObject private var shortcutManager: ShortcutManager
    @Environment(\.dismiss) private var dismiss
    @State private var newProfileName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Profils sauvegardés") {
                    ForEach(shortcutManager.profiles) { profile in
                        HStack {
                            Text(profile.name)
                            Spacer()
                            Button("Charger") {
                                shortcutManager.loadProfile(profile)
                                dismiss()
                            }
                            Button(role: .destructive) {
                                shortcutManager.deleteProfile(profile)
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                    }

                    if shortcutManager.profiles.isEmpty {
                        Text("Aucun profil sauvegardé")
                            .foregroundColor(.secondary)
                    }
                }

                Section("Nouveau profil") {
                    TextField("Nom du profil", text: $newProfileName)
                    Button("Sauvegarder la configuration actuelle") {
                        guard !newProfileName.isEmpty else { return }
                        shortcutManager.saveCurrentAsProfile(name: newProfileName)
                        newProfileName = ""
                    }
                    .disabled(newProfileName.isEmpty)
                }
            }
            .navigationTitle("Profils de raccourcis")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 300)
    }
}

// MARK: - Backup Settings

struct BackupSettingsView: View {
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var lastBackupDate: Date?
    @AppStorage("autoBackup") private var autoBackup = true
    @AppStorage("backupFrequency") private var backupFrequency = "daily"

    var body: some View {
        Form {
            Section {
                Toggle("Sauvegarde automatique iCloud", isOn: $autoBackup)
                    .accessibilityLabel("Sauvegarde automatique sur iCloud")

                if autoBackup {
                    Picker("Fréquence", selection: $backupFrequency) {
                        Text("Quotidienne").tag("daily")
                        Text("Hebdomadaire").tag("weekly")
                        Text("Mensuelle").tag("monthly")
                    }
                    .accessibilityLabel("Fréquence de sauvegarde")
                }

                if let lastBackup = lastBackupDate {
                    LabeledContent("Dernière sauvegarde") {
                        Text(lastBackup, style: .relative)
                    }
                    .accessibilityLabel("Dernière sauvegarde: \(lastBackup.formatted())")
                }
            } header: {
                Text("Sauvegarde automatique")
            }

            Section {
                Button("Exporter une sauvegarde...") {
                    isExporting = true
                }
                .accessibilityLabel("Exporter une sauvegarde chiffrée")
                .accessibilityHint("Crée un fichier de sauvegarde protégé par mot de passe")

                Button("Importer une sauvegarde...") {
                    isImporting = true
                }
                .accessibilityLabel("Importer une sauvegarde")
                .accessibilityHint("Restaure les données depuis un fichier de sauvegarde")
            } header: {
                Text("Sauvegarde manuelle")
            } footer: {
                Text("Les sauvegardes manuelles sont chiffrées avec un mot de passe de votre choix.")
            }

            Section {
                Text("Vos données sont synchronisées automatiquement avec iCloud et chiffrées de bout en bout.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("Synchronisation iCloud")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Security Settings

struct SecuritySettingsView: View {
    @AppStorage("requireAuthentication") private var requireAuthentication = true
    @AppStorage("autoLockMinutes") private var autoLockMinutes = 5
    @AppStorage("auditLogging") private var auditLogging = true

    var body: some View {
        Form {
            Section {
                Toggle("Exiger l'authentification au démarrage", isOn: $requireAuthentication)
                    .accessibilityLabel("Exiger l'authentification au démarrage")
                    .accessibilityHint("Utilise Touch ID ou le mot de passe système")

                if requireAuthentication {
                    Picker("Verrouillage automatique", selection: $autoLockMinutes) {
                        Text("1 minute").tag(1)
                        Text("5 minutes").tag(5)
                        Text("15 minutes").tag(15)
                        Text("30 minutes").tag(30)
                        Text("Jamais").tag(0)
                    }
                    .accessibilityLabel("Délai de verrouillage automatique")
                }
            } header: {
                Text("Authentification")
            }

            Section {
                Toggle("Journal d'audit", isOn: $auditLogging)
                    .accessibilityLabel("Activer le journal d'audit")
                    .accessibilityHint("Enregistre toutes les actions sur les données patients")

                Button("Voir le journal d'audit...") {
                    // Show audit log
                }
                .disabled(!auditLogging)
                .accessibilityLabel("Voir le journal d'audit")
            } header: {
                Text("Audit")
            } footer: {
                Text("Le journal d'audit enregistre qui a accédé aux données et quand, conformément aux exigences RGPD.")
            }

            Section {
                LabeledContent("Chiffrement") {
                    Text("AES-256-GCM")
                }
                .accessibilityLabel("Algorithme de chiffrement: AES-256-GCM")

                LabeledContent("Stockage des clés") {
                    Text("Trousseau macOS")
                }
                .accessibilityLabel("Stockage des clés dans le Trousseau macOS")
            } header: {
                Text("Chiffrement")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

#Preview {
    SettingsView()
        .environmentObject(ThemeManager())
        .environmentObject(ShortcutManager())
}
