import SwiftUI

/// Main app content view with navigation
struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationSplitView(
            columnVisibility: $appState.showSidebar.toColumnVisibility()
        ) {
            // Sidebar
            SidebarView()
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 300)
        } detail: {
            // Main content
            detailView
        }
        .background(theme.background)
        .sheet(isPresented: $appState.showGlobalSearch) {
            GlobalSearchView()
        }
        .sheet(isPresented: $appState.showCommandPalette) {
            CommandPaletteView()
        }
        .sheet(isPresented: $appState.showNewPatient) {
            PatientEditorView(mode: .create)
        }
        .sheet(isPresented: $appState.showNewAppointment) {
            AppointmentEditorView(mode: .create)
        }
        .alert(item: $appState.alertMessage) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch appState.selectedSection {
        case .patients:
            PatientListView()
        case .calendar:
            CalendarView()
        case .search:
            SearchView()
        case .settings:
            SettingsView()
        }
    }
}

/// Sidebar navigation
struct SidebarView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.theme) private var theme

    var body: some View {
        List(AppSection.allCases, selection: $appState.selectedSection) { section in
            Label(section.rawValue, systemImage: section.icon)
                .tag(section)
                .accessibilityLabel(section.accessibilityLabel)
        }
        .listStyle(.sidebar)
        .navigationTitle("HumanCare")
        .accessibilityLabel("Navigation principale")
    }
}

// MARK: - Placeholder Views

struct PatientListView: View {
    @EnvironmentObject private var appState: AppState
    @State private var patients = Patient.samples
    @State private var searchText = ""
    @State private var selectedPatient: Patient?

    var filteredPatients: [Patient] {
        if searchText.isEmpty {
            return patients
        }
        return patients.filter { $0.searchText.contains(searchText.lowercased()) }
    }

    var body: some View {
        NavigationSplitView {
            List(filteredPatients, selection: $selectedPatient) { patient in
                PatientRowView(patient: patient)
                    .tag(patient)
            }
            .searchable(text: $searchText, prompt: "Rechercher un patient")
            .navigationTitle("Patients")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        appState.showNewPatient = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Ajouter un patient")
                    .keyboardShortcut("n", modifiers: .command)
                }
            }
        } detail: {
            if let patient = selectedPatient {
                PatientDetailView(patient: patient)
            } else {
                ContentUnavailableView(
                    "Aucun patient sélectionné",
                    systemImage: "person.crop.circle",
                    description: Text("Sélectionnez un patient dans la liste")
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Liste des patients")
    }
}

struct PatientRowView: View {
    let patient: Patient
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(patient.displayName)
                .font(.headline)
                .foregroundColor(theme.primaryText)

            if let phone = patient.phonePrimary {
                Text(phone)
                    .font(.caption)
                    .foregroundColor(theme.secondaryText)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(patient.accessibilityLabel)
        .accessibilityHint(patient.accessibilityHint)
    }
}

struct PatientDetailView: View {
    let patient: Patient
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            PatientInfoTab(patient: patient)
                .tabItem { Label("Informations", systemImage: "person") }
                .tag(0)

            PatientMedicalTab(patient: patient)
                .tabItem { Label("Médical", systemImage: "heart.text.square") }
                .tag(1)

            PatientAppointmentsTab(patient: patient)
                .tabItem { Label("Rendez-vous", systemImage: "calendar") }
                .tag(2)

            PatientDocumentsTab(patient: patient)
                .tabItem { Label("Documents", systemImage: "doc") }
                .tag(3)

            PatientBillingTab(patient: patient)
                .tabItem { Label("Facturation", systemImage: "eurosign.circle") }
                .tag(4)
        }
        .navigationTitle(patient.fullName)
        .accessibilityLabel("Dossier de \(patient.fullName)")
    }
}

// Patient tab placeholders
struct PatientInfoTab: View {
    let patient: Patient
    var body: some View {
        Form {
            Section("Identité") {
                LabeledContent("Nom", value: patient.lastName)
                LabeledContent("Prénom", value: patient.firstName)
                if let age = patient.age {
                    LabeledContent("Âge", value: "\(age) ans")
                }
                if let gender = patient.gender {
                    LabeledContent("Genre", value: gender.displayName)
                }
            }

            Section("Contact") {
                if let email = patient.email {
                    LabeledContent("Email", value: email)
                }
                if let phone = patient.phonePrimary {
                    LabeledContent("Téléphone", value: phone)
                }
                if let address = patient.formattedAddress {
                    LabeledContent("Adresse", value: address)
                }
            }
        }
        .formStyle(.grouped)
        .accessibilityLabel("Informations du patient")
    }
}

struct PatientMedicalTab: View {
    let patient: Patient
    var body: some View {
        ContentUnavailableView(
            "Dossier médical",
            systemImage: "heart.text.square",
            description: Text("Le dossier médical sera affiché ici")
        )
    }
}

struct PatientAppointmentsTab: View {
    let patient: Patient
    var body: some View {
        ContentUnavailableView(
            "Rendez-vous",
            systemImage: "calendar",
            description: Text("Les rendez-vous seront affichés ici")
        )
    }
}

struct PatientDocumentsTab: View {
    let patient: Patient
    var body: some View {
        ContentUnavailableView(
            "Documents",
            systemImage: "doc",
            description: Text("Les documents seront affichés ici")
        )
    }
}

struct PatientBillingTab: View {
    let patient: Patient
    var body: some View {
        ContentUnavailableView(
            "Facturation",
            systemImage: "eurosign.circle",
            description: Text("La facturation sera affichée ici")
        )
    }
}

struct CalendarView: View {
    var body: some View {
        ContentUnavailableView(
            "Calendrier",
            systemImage: "calendar",
            description: Text("Le calendrier sera affiché ici")
        )
        .navigationTitle("Calendrier")
    }
}

struct SearchView: View {
    @State private var searchText = ""

    var body: some View {
        VStack {
            TextField("Rechercher...", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .padding()
                .accessibilityLabel("Champ de recherche")

            Spacer()

            ContentUnavailableView(
                "Recherche",
                systemImage: "magnifyingglass",
                description: Text("Entrez un terme de recherche")
            )
        }
        .navigationTitle("Recherche")
    }
}

struct GlobalSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            VStack {
                TextField("Recherche globale...", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding()
                    .accessibilityLabel("Recherche globale")

                Spacer()
            }
            .navigationTitle("Recherche")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
}

struct CommandPaletteView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var commandText = ""

    var body: some View {
        NavigationStack {
            VStack {
                TextField("Commande...", text: $commandText)
                    .textFieldStyle(.roundedBorder)
                    .padding()
                    .accessibilityLabel("Palette de commandes")

                List {
                    Text("Nouveau patient").accessibilityLabel("Commande: Nouveau patient")
                    Text("Nouveau rendez-vous").accessibilityLabel("Commande: Nouveau rendez-vous")
                    Text("Rechercher...").accessibilityLabel("Commande: Rechercher")
                }

                Spacer()
            }
            .navigationTitle("Commandes")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 300)
    }
}

struct PatientEditorView: View {
    enum Mode { case create, edit }
    let mode: Mode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Identité") {
                    TextField("Prénom", text: .constant(""))
                        .accessibilityLabel("Prénom du patient")
                    TextField("Nom", text: .constant(""))
                        .accessibilityLabel("Nom du patient")
                }
            }
            .navigationTitle(mode == .create ? "Nouveau patient" : "Modifier patient")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { dismiss() }
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
}

struct AppointmentEditorView: View {
    enum Mode { case create, edit }
    let mode: Mode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Rendez-vous") {
                    DatePicker("Date", selection: .constant(Date()))
                        .accessibilityLabel("Date du rendez-vous")
                }
            }
            .navigationTitle(mode == .create ? "Nouveau rendez-vous" : "Modifier rendez-vous")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { dismiss() }
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
}

// MARK: - Helpers

extension Binding where Value == Bool {
    func toColumnVisibility() -> Binding<NavigationSplitViewVisibility> {
        Binding<NavigationSplitViewVisibility>(
            get: { self.wrappedValue ? .all : .detailOnly },
            set: { self.wrappedValue = $0 != .detailOnly }
        )
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
        .environmentObject(ThemeManager())
        .environmentObject(ShortcutManager())
}
