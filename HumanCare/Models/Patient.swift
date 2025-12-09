import Foundation

/// Patient model representing a single patient record
struct Patient: Identifiable, Codable, Hashable {
    let id: UUID
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Identity

    var firstName: String
    var lastName: String
    var birthDate: Date?
    var gender: Gender?
    var nationalID: String?  // Numéro de sécurité sociale

    // MARK: - Contact

    var email: String?
    var phonePrimary: String?
    var phoneSecondary: String?

    // MARK: - Address

    var addressLine1: String?
    var addressLine2: String?
    var city: String?
    var postalCode: String?
    var country: String

    // MARK: - Medical

    var bloodType: BloodType?
    var allergies: [String]
    var chronicConditions: [String]
    var emergencyContactName: String?
    var emergencyContactPhone: String?

    // MARK: - Insurance

    var insuranceProvider: String?
    var insuranceNumber: String?
    var insuranceExpiry: Date?

    // MARK: - Metadata

    var notes: String?
    var isActive: Bool

    // MARK: - Sync

    var syncID: String?
    var syncStatus: SyncStatus

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        firstName: String,
        lastName: String,
        birthDate: Date? = nil,
        gender: Gender? = nil,
        nationalID: String? = nil,
        email: String? = nil,
        phonePrimary: String? = nil,
        phoneSecondary: String? = nil,
        addressLine1: String? = nil,
        addressLine2: String? = nil,
        city: String? = nil,
        postalCode: String? = nil,
        country: String = "FR",
        bloodType: BloodType? = nil,
        allergies: [String] = [],
        chronicConditions: [String] = [],
        emergencyContactName: String? = nil,
        emergencyContactPhone: String? = nil,
        insuranceProvider: String? = nil,
        insuranceNumber: String? = nil,
        insuranceExpiry: Date? = nil,
        notes: String? = nil,
        isActive: Bool = true,
        syncStatus: SyncStatus = .pending
    ) {
        self.id = id
        self.createdAt = Date()
        self.updatedAt = Date()
        self.firstName = firstName
        self.lastName = lastName
        self.birthDate = birthDate
        self.gender = gender
        self.nationalID = nationalID
        self.email = email
        self.phonePrimary = phonePrimary
        self.phoneSecondary = phoneSecondary
        self.addressLine1 = addressLine1
        self.addressLine2 = addressLine2
        self.city = city
        self.postalCode = postalCode
        self.country = country
        self.bloodType = bloodType
        self.allergies = allergies
        self.chronicConditions = chronicConditions
        self.emergencyContactName = emergencyContactName
        self.emergencyContactPhone = emergencyContactPhone
        self.insuranceProvider = insuranceProvider
        self.insuranceNumber = insuranceNumber
        self.insuranceExpiry = insuranceExpiry
        self.notes = notes
        self.isActive = isActive
        self.syncStatus = syncStatus
    }

    // MARK: - Computed Properties

    var fullName: String {
        "\(firstName) \(lastName)"
    }

    var displayName: String {
        "\(lastName.uppercased()) \(firstName)"
    }

    var age: Int? {
        guard let birthDate else { return nil }
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year], from: birthDate, to: Date())
        return components.year
    }

    var formattedAddress: String? {
        var components: [String] = []
        if let addressLine1, !addressLine1.isEmpty {
            components.append(addressLine1)
        }
        if let addressLine2, !addressLine2.isEmpty {
            components.append(addressLine2)
        }
        if let postalCode, let city {
            components.append("\(postalCode) \(city)")
        }
        return components.isEmpty ? nil : components.joined(separator: "\n")
    }

    /// Search text for full-text search
    var searchText: String {
        [firstName, lastName, email, phonePrimary, nationalID]
            .compactMap { $0 }
            .joined(separator: " ")
            .lowercased()
    }
}

// MARK: - Enums

enum Gender: String, Codable, CaseIterable {
    case male = "M"
    case female = "F"
    case other = "O"
    case unknown = "U"

    var displayName: String {
        switch self {
        case .male: return "Homme"
        case .female: return "Femme"
        case .other: return "Autre"
        case .unknown: return "Non précisé"
        }
    }
}

enum BloodType: String, Codable, CaseIterable {
    case aPositive = "A+"
    case aNegative = "A-"
    case bPositive = "B+"
    case bNegative = "B-"
    case abPositive = "AB+"
    case abNegative = "AB-"
    case oPositive = "O+"
    case oNegative = "O-"

    var displayName: String { rawValue }
}

enum SyncStatus: String, Codable {
    case pending
    case synced
    case conflict
}

// MARK: - Accessibility

extension Patient {
    var accessibilityLabel: String {
        var label = displayName
        if let age {
            label += ", \(age) ans"
        }
        if !isActive {
            label += ", inactif"
        }
        return label
    }

    var accessibilityHint: String {
        "Double-cliquez pour ouvrir le dossier patient"
    }
}

// MARK: - Sample Data

extension Patient {
    static let sample = Patient(
        firstName: "Marie",
        lastName: "Dupont",
        birthDate: Calendar.current.date(byAdding: .year, value: -45, to: Date()),
        gender: .female,
        email: "marie.dupont@email.fr",
        phonePrimary: "06 12 34 56 78",
        city: "Paris",
        postalCode: "75001"
    )

    static let samples: [Patient] = [
        Patient(firstName: "Marie", lastName: "Dupont", gender: .female),
        Patient(firstName: "Jean", lastName: "Martin", gender: .male),
        Patient(firstName: "Sophie", lastName: "Bernard", gender: .female),
        Patient(firstName: "Pierre", lastName: "Thomas", gender: .male),
        Patient(firstName: "Claire", lastName: "Robert", gender: .female),
    ]
}
