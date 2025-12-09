import SwiftUI
import Combine

/// Main navigation sections
enum AppSection: String, CaseIterable, Identifiable {
    case patients = "Patients"
    case calendar = "Calendrier"
    case search = "Recherche"
    case settings = "Préférences"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .patients: return "person.2"
        case .calendar: return "calendar"
        case .search: return "magnifyingglass"
        case .settings: return "gearshape"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .patients: return String(localized: "section.patients", defaultValue: "Patients")
        case .calendar: return String(localized: "section.calendar", defaultValue: "Calendrier")
        case .search: return String(localized: "section.search", defaultValue: "Recherche")
        case .settings: return String(localized: "section.settings", defaultValue: "Préférences")
        }
    }
}

/// Global app state
@MainActor
final class AppState: ObservableObject {

    // MARK: - Navigation

    @Published var selectedSection: AppSection = .patients
    @Published var selectedPatientID: UUID?

    // MARK: - UI State

    @Published var showSidebar = true
    @Published var showInspector = false
    @Published var showGlobalSearch = false
    @Published var showCommandPalette = false
    @Published var showNewPatient = false
    @Published var showNewAppointment = false

    // MARK: - Search

    @Published var globalSearchQuery = ""

    // MARK: - Alerts

    @Published var alertMessage: AlertMessage?

    // MARK: - Data State

    @Published var isLoading = false
    @Published var isSyncing = false

    // MARK: - Initialization

    init() {
        setupSubscriptions()
    }

    private func setupSubscriptions() {
        // Add any Combine subscriptions here
    }

    // MARK: - Actions

    func navigateToPatient(_ patientID: UUID) {
        selectedSection = .patients
        selectedPatientID = patientID
    }

    func showError(_ message: String) {
        alertMessage = AlertMessage(title: "Erreur", message: message, type: .error)
    }

    func showSuccess(_ message: String) {
        alertMessage = AlertMessage(title: "Succès", message: message, type: .success)
    }
}

/// Alert message model
struct AlertMessage: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let type: AlertType

    enum AlertType {
        case info
        case success
        case warning
        case error
    }
}
