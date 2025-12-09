import Foundation

/// Appointment model
struct Appointment: Identifiable, Codable, Hashable {
    let id: UUID
    var patientID: UUID
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Scheduling

    var startTime: Date
    var endTime: Date

    // MARK: - Details

    var type: AppointmentType
    var status: AppointmentStatus
    var reason: String?
    var notes: String?

    // MARK: - Reminders

    var reminderSent: Bool
    var reminderTime: Date?

    // MARK: - Sync

    var syncID: String?
    var syncStatus: SyncStatus

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        patientID: UUID,
        startTime: Date,
        endTime: Date,
        type: AppointmentType = .consultation,
        status: AppointmentStatus = .scheduled,
        reason: String? = nil,
        notes: String? = nil,
        reminderTime: Date? = nil
    ) {
        self.id = id
        self.patientID = patientID
        self.createdAt = Date()
        self.updatedAt = Date()
        self.startTime = startTime
        self.endTime = endTime
        self.type = type
        self.status = status
        self.reason = reason
        self.notes = notes
        self.reminderSent = false
        self.reminderTime = reminderTime
        self.syncStatus = .pending
    }

    // MARK: - Computed Properties

    var durationMinutes: Int {
        Int(endTime.timeIntervalSince(startTime) / 60)
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(startTime)
    }

    var isPast: Bool {
        endTime < Date()
    }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "fr_FR")
        return "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter.string(from: startTime)
    }
}

// MARK: - Enums

enum AppointmentType: String, Codable, CaseIterable {
    case consultation
    case followUp = "follow_up"
    case emergency
    case procedure
    case other

    var displayName: String {
        switch self {
        case .consultation: return "Consultation"
        case .followUp: return "Suivi"
        case .emergency: return "Urgence"
        case .procedure: return "Acte médical"
        case .other: return "Autre"
        }
    }

    var icon: String {
        switch self {
        case .consultation: return "stethoscope"
        case .followUp: return "arrow.clockwise"
        case .emergency: return "exclamationmark.triangle"
        case .procedure: return "cross.case"
        case .other: return "calendar"
        }
    }
}

enum AppointmentStatus: String, Codable, CaseIterable {
    case scheduled
    case confirmed
    case arrived
    case inProgress = "in_progress"
    case completed
    case cancelled
    case noShow = "no_show"

    var displayName: String {
        switch self {
        case .scheduled: return "Programmé"
        case .confirmed: return "Confirmé"
        case .arrived: return "Arrivé"
        case .inProgress: return "En cours"
        case .completed: return "Terminé"
        case .cancelled: return "Annulé"
        case .noShow: return "Absent"
        }
    }

    var color: String {
        switch self {
        case .scheduled: return "blue"
        case .confirmed: return "green"
        case .arrived: return "orange"
        case .inProgress: return "purple"
        case .completed: return "gray"
        case .cancelled: return "red"
        case .noShow: return "red"
        }
    }
}

// MARK: - Accessibility

extension Appointment {
    var accessibilityLabel: String {
        "\(type.displayName), \(formattedDate) à \(formattedTime)"
    }

    var accessibilityValue: String {
        status.displayName
    }

    var accessibilityHint: String {
        "Double-cliquez pour voir les détails du rendez-vous"
    }
}
