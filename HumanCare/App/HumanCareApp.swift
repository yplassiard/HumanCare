import SwiftUI

@main
struct HumanCareApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var themeManager = ThemeManager()
    @StateObject private var shortcutManager = ShortcutManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(themeManager)
                .environmentObject(shortcutManager)
                .environment(\.theme, themeManager.currentTheme)
        }
        .commands {
            // Patient Commands
            CommandGroup(after: .newItem) {
                Button("Nouveau patient") {
                    appState.showNewPatient = true
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("Nouveau rendez-vous") {
                    appState.showNewAppointment = true
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            }

            // Navigation Commands
            CommandGroup(replacing: .sidebar) {
                Button("Barre latérale") {
                    appState.showSidebar.toggle()
                }
                .keyboardShortcut("\\", modifiers: .command)

                Button("Inspecteur") {
                    appState.showInspector.toggle()
                }
                .keyboardShortcut("i", modifiers: [.command, .option])

                Divider()

                Button("Patients") {
                    appState.selectedSection = .patients
                }
                .keyboardShortcut("1", modifiers: .command)

                Button("Calendrier") {
                    appState.selectedSection = .calendar
                }
                .keyboardShortcut("2", modifiers: .command)

                Button("Recherche") {
                    appState.selectedSection = .search
                }
                .keyboardShortcut("3", modifiers: .command)

                Button("Préférences") {
                    appState.selectedSection = .settings
                }
                .keyboardShortcut("4", modifiers: .command)
            }

            // Search Commands
            CommandGroup(after: .textEditing) {
                Button("Recherche globale") {
                    appState.showGlobalSearch = true
                }
                .keyboardShortcut("f", modifiers: .command)

                Button("Palette de commandes") {
                    appState.showCommandPalette = true
                }
                .keyboardShortcut("k", modifiers: .command)
            }
        }

        Settings {
            SettingsView()
                .environmentObject(themeManager)
                .environmentObject(shortcutManager)
        }
    }
}
