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

// MARK: - Patient List View

struct PatientListView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var patientStore = PatientStore.shared
    @State private var searchText = ""
    @State private var selectedPatientID: UUID?

    var filteredPatients: [Patient] {
        patientStore.search(query: searchText)
    }

    var body: some View {
        NavigationSplitView {
            List(filteredPatients, selection: $selectedPatientID) { patient in
                PatientRowView(patient: patient)
                    .tag(patient.id)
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
            if let patientID = selectedPatientID,
               let index = patientStore.patients.firstIndex(where: { $0.id == patientID }) {
                PatientDetailView(patient: $patientStore.patients[index])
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
            HStack {
                Text(patient.displayName)
                    .font(.headline)
                    .foregroundColor(theme.primaryText)

                if !patient.isActive {
                    Text("Inactif")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.3))
                        .cornerRadius(4)
                }
            }

            HStack {
                if let phone = patient.phonePrimary {
                    Text(phone)
                        .font(.caption)
                        .foregroundColor(theme.secondaryText)
                }

                if let age = patient.age {
                    Text("•")
                        .foregroundColor(theme.secondaryText)
                    Text("\(age) ans")
                        .font(.caption)
                        .foregroundColor(theme.secondaryText)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(patient.accessibilityLabel)
        .accessibilityHint(patient.accessibilityHint)
    }
}

struct PatientDetailView: View {
    @Binding var patient: Patient
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            PatientInfoTab(patient: $patient)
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

// MARK: - Calendar View

struct CalendarView: View {
    @StateObject private var appointmentStore = AppointmentStore.shared
    @StateObject private var patientStore = PatientStore.shared
    @State private var selectedDate = Date()
    @State private var showNewAppointment = false

    var appointmentsForSelectedDate: [Appointment] {
        appointmentStore.appointments.filter { appointment in
            Calendar.current.isDate(appointment.startTime, inSameDayAs: selectedDate)
        }.sorted { $0.startTime < $1.startTime }
    }

    var body: some View {
        HSplitView {
            // Calendar picker
            VStack {
                DatePicker(
                    "Date",
                    selection: $selectedDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .padding()

                Spacer()
            }
            .frame(minWidth: 280, maxWidth: 320)

            // Appointments list
            VStack(alignment: .leading) {
                HStack {
                    Text(selectedDate.formatted(date: .complete, time: .omitted))
                        .font(.title2.bold())

                    Spacer()

                    Button {
                        showNewAppointment = true
                    } label: {
                        Label("Nouveau", systemImage: "plus")
                    }
                    .accessibilityLabel("Nouveau rendez-vous")
                }
                .padding()

                if appointmentsForSelectedDate.isEmpty {
                    ContentUnavailableView(
                        "Aucun rendez-vous",
                        systemImage: "calendar",
                        description: Text("Aucun rendez-vous prévu ce jour")
                    )
                } else {
                    List(appointmentsForSelectedDate) { appointment in
                        CalendarAppointmentRow(
                            appointment: appointment,
                            patient: patientStore.patient(for: appointment.patientID)
                        )
                    }
                }
            }
        }
        .navigationTitle("Calendrier")
        .sheet(isPresented: $showNewAppointment) {
            AppointmentEditorView(mode: .create)
        }
    }
}

struct CalendarAppointmentRow: View {
    let appointment: Appointment
    let patient: Patient?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(appointment.formattedTime)
                    .font(.headline)

                if let patient = patient {
                    Text(patient.displayName)
                        .font(.body)
                }

                HStack {
                    Label(appointment.type.displayName, systemImage: appointment.type.icon)
                        .font(.caption)

                    if let reason = appointment.reason {
                        Text("• \(reason)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()

            Text(appointment.status.displayName)
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.2))
                .foregroundColor(statusColor)
                .cornerRadius(4)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(appointment.formattedTime), \(patient?.displayName ?? "Patient inconnu"), \(appointment.type.displayName)")
    }

    var statusColor: Color {
        switch appointment.status {
        case .scheduled, .confirmed: return .blue
        case .arrived, .inProgress: return .orange
        case .completed: return .green
        case .cancelled, .noShow: return .red
        }
    }
}

// MARK: - Search View

struct SearchView: View {
    @StateObject private var patientStore = PatientStore.shared
    @State private var searchText = ""

    var searchResults: [Patient] {
        guard !searchText.isEmpty else { return [] }
        return patientStore.search(query: searchText)
    }

    var body: some View {
        VStack {
            TextField("Rechercher un patient...", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .padding()
                .accessibilityLabel("Champ de recherche")

            if searchText.isEmpty {
                ContentUnavailableView(
                    "Recherche",
                    systemImage: "magnifyingglass",
                    description: Text("Entrez un nom, email ou téléphone")
                )
            } else if searchResults.isEmpty {
                ContentUnavailableView(
                    "Aucun résultat",
                    systemImage: "magnifyingglass",
                    description: Text("Aucun patient ne correspond à \"\(searchText)\"")
                )
            } else {
                List(searchResults) { patient in
                    NavigationLink(value: patient) {
                        PatientRowView(patient: patient)
                    }
                }
            }
        }
        .navigationTitle("Recherche")
    }
}

// MARK: - Global Search View

struct GlobalSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @StateObject private var patientStore = PatientStore.shared
    @State private var searchText = ""

    var searchResults: [Patient] {
        guard !searchText.isEmpty else { return [] }
        return patientStore.search(query: searchText)
    }

    var body: some View {
        NavigationStack {
            VStack {
                TextField("Recherche globale...", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding()
                    .accessibilityLabel("Recherche globale")

                if searchResults.isEmpty && !searchText.isEmpty {
                    Text("Aucun résultat")
                        .foregroundColor(.secondary)
                        .padding()
                } else {
                    List(searchResults) { patient in
                        Button {
                            appState.navigateToPatient(patient.id)
                            dismiss()
                        } label: {
                            PatientRowView(patient: patient)
                        }
                        .buttonStyle(.plain)
                    }
                }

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

// MARK: - Command Palette View

struct CommandPaletteView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @State private var commandText = ""

    struct Command: Identifiable {
        let id = UUID()
        let name: String
        let icon: String
        let shortcut: String
        let action: () -> Void
    }

    var commands: [Command] {
        [
            Command(name: "Nouveau patient", icon: "person.badge.plus", shortcut: "⌘N") {
                appState.showNewPatient = true
                dismiss()
            },
            Command(name: "Nouveau rendez-vous", icon: "calendar.badge.plus", shortcut: "⌘⇧N") {
                appState.showNewAppointment = true
                dismiss()
            },
            Command(name: "Aller aux patients", icon: "person.2", shortcut: "⌘1") {
                appState.selectedSection = .patients
                dismiss()
            },
            Command(name: "Aller au calendrier", icon: "calendar", shortcut: "⌘2") {
                appState.selectedSection = .calendar
                dismiss()
            },
            Command(name: "Recherche", icon: "magnifyingglass", shortcut: "⌘3") {
                appState.selectedSection = .search
                dismiss()
            },
            Command(name: "Préférences", icon: "gearshape", shortcut: "⌘4") {
                appState.selectedSection = .settings
                dismiss()
            },
        ]
    }

    var filteredCommands: [Command] {
        guard !commandText.isEmpty else { return commands }
        return commands.filter { $0.name.lowercased().contains(commandText.lowercased()) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TextField("Tapez une commande...", text: $commandText)
                    .textFieldStyle(.roundedBorder)
                    .padding()
                    .accessibilityLabel("Palette de commandes")

                Divider()

                List(filteredCommands) { command in
                    Button {
                        command.action()
                    } label: {
                        HStack {
                            Image(systemName: command.icon)
                                .frame(width: 24)

                            Text(command.name)

                            Spacer()

                            Text(command.shortcut)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(command.name), raccourci \(command.shortcut)")
                }
            }
            .navigationTitle("Commandes")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                        .keyboardShortcut(.escape)
                }
            }
        }
        .frame(minWidth: 400, minHeight: 300)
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
