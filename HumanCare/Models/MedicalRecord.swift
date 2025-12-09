import Foundation

/// Medical record for a patient visit
struct MedicalRecord: Identifiable, Codable, Hashable {
    let id: UUID
    var patientID: UUID
    var appointmentID: UUID?
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Visit Info

    var visitDate: Date
    var chiefComplaint: String?

    // MARK: - Vitals

    var vitals: Vitals?

    // MARK: - SOAP Notes

    var subjective: String?   // Patient's description
    var objective: String?    // Clinical findings
    var assessment: String?   // Diagnosis/impression
    var plan: String?         // Treatment plan

    // MARK: - Sync

    var syncID: String?
    var syncStatus: SyncStatus

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        patientID: UUID,
        appointmentID: UUID? = nil,
        visitDate: Date = Date(),
        chiefComplaint: String? = nil,
        vitals: Vitals? = nil,
        subjective: String? = nil,
        objective: String? = nil,
        assessment: String? = nil,
        plan: String? = nil
    ) {
        self.id = id
        self.patientID = patientID
        self.appointmentID = appointmentID
        self.createdAt = Date()
        self.updatedAt = Date()
        self.visitDate = visitDate
        self.chiefComplaint = chiefComplaint
        self.vitals = vitals
        self.subjective = subjective
        self.objective = objective
        self.assessment = assessment
        self.plan = plan
        self.syncStatus = .pending
    }
}

/// Patient vital signs
struct Vitals: Codable, Hashable {
    var weightKg: Double?
    var heightCm: Double?
    var bloodPressureSystolic: Int?
    var bloodPressureDiastolic: Int?
    var heartRate: Int?
    var temperatureCelsius: Double?
    var respiratoryRate: Int?
    var oxygenSaturation: Int?

    // MARK: - Computed Properties

    var bmi: Double? {
        guard let weight = weightKg, let height = heightCm, height > 0 else {
            return nil
        }
        let heightMeters = height / 100
        return weight / (heightMeters * heightMeters)
    }

    var bloodPressureDisplay: String? {
        guard let systolic = bloodPressureSystolic,
              let diastolic = bloodPressureDiastolic else {
            return nil
        }
        return "\(systolic)/\(diastolic) mmHg"
    }

    var temperatureDisplay: String? {
        guard let temp = temperatureCelsius else { return nil }
        return String(format: "%.1f°C", temp)
    }
}

/// Diagnosis record
struct Diagnosis: Identifiable, Codable, Hashable {
    let id: UUID
    var patientID: UUID
    var medicalRecordID: UUID?
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Diagnosis

    var icd10Code: String?
    var description: String
    var type: DiagnosisType
    var status: DiagnosisStatus

    // MARK: - Timeline

    var onsetDate: Date?
    var resolvedDate: Date?

    // MARK: - Notes

    var notes: String?

    // MARK: - Sync

    var syncID: String?
    var syncStatus: SyncStatus

    init(
        id: UUID = UUID(),
        patientID: UUID,
        medicalRecordID: UUID? = nil,
        icd10Code: String? = nil,
        description: String,
        type: DiagnosisType = .primary,
        status: DiagnosisStatus = .active,
        onsetDate: Date? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.patientID = patientID
        self.medicalRecordID = medicalRecordID
        self.createdAt = Date()
        self.updatedAt = Date()
        self.icd10Code = icd10Code
        self.description = description
        self.type = type
        self.status = status
        self.onsetDate = onsetDate
        self.notes = notes
        self.syncStatus = .pending
    }
}

enum DiagnosisType: String, Codable, CaseIterable {
    case primary
    case secondary
    case differential

    var displayName: String {
        switch self {
        case .primary: return "Principal"
        case .secondary: return "Secondaire"
        case .differential: return "Différentiel"
        }
    }
}

enum DiagnosisStatus: String, Codable, CaseIterable {
    case active
    case resolved
    case chronic
    case ruledOut = "ruled_out"

    var displayName: String {
        switch self {
        case .active: return "Actif"
        case .resolved: return "Résolu"
        case .chronic: return "Chronique"
        case .ruledOut: return "Écarté"
        }
    }
}

/// Treatment record
struct Treatment: Identifiable, Codable, Hashable {
    let id: UUID
    var patientID: UUID
    var medicalRecordID: UUID?
    var diagnosisID: UUID?
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Treatment

    var code: String?  // CPT/CCAM code
    var name: String
    var treatmentDescription: String?

    // MARK: - Timeline

    var performedDate: Date?
    var status: TreatmentStatus

    // MARK: - Outcome

    var outcome: String?
    var complications: String?

    // MARK: - Sync

    var syncID: String?
    var syncStatus: SyncStatus

    init(
        id: UUID = UUID(),
        patientID: UUID,
        medicalRecordID: UUID? = nil,
        diagnosisID: UUID? = nil,
        code: String? = nil,
        name: String,
        treatmentDescription: String? = nil,
        performedDate: Date? = nil,
        status: TreatmentStatus = .planned
    ) {
        self.id = id
        self.patientID = patientID
        self.medicalRecordID = medicalRecordID
        self.diagnosisID = diagnosisID
        self.createdAt = Date()
        self.updatedAt = Date()
        self.code = code
        self.name = name
        self.treatmentDescription = treatmentDescription
        self.performedDate = performedDate
        self.status = status
        self.syncStatus = .pending
    }
}

enum TreatmentStatus: String, Codable, CaseIterable {
    case planned
    case inProgress = "in_progress"
    case completed
    case cancelled

    var displayName: String {
        switch self {
        case .planned: return "Planifié"
        case .inProgress: return "En cours"
        case .completed: return "Terminé"
        case .cancelled: return "Annulé"
        }
    }
}

/// Prescription record
struct Prescription: Identifiable, Codable, Hashable {
    let id: UUID
    var patientID: UUID
    var medicalRecordID: UUID?
    var diagnosisID: UUID?
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Medication

    var medicationName: String
    var dosage: String
    var frequency: PrescriptionFrequency
    var frequencyCustom: String?
    var route: MedicationRoute

    // MARK: - Duration

    var startDate: Date
    var endDate: Date?
    var quantity: Int?
    var refills: Int

    // MARK: - Status

    var status: PrescriptionStatus
    var discontinueReason: String?

    // MARK: - Instructions

    var instructions: String?

    // MARK: - Sync

    var syncID: String?
    var syncStatus: SyncStatus

    init(
        id: UUID = UUID(),
        patientID: UUID,
        medicalRecordID: UUID? = nil,
        diagnosisID: UUID? = nil,
        medicationName: String,
        dosage: String,
        frequency: PrescriptionFrequency = .onceDaily,
        route: MedicationRoute = .oral,
        startDate: Date = Date(),
        endDate: Date? = nil,
        quantity: Int? = nil,
        refills: Int = 0,
        instructions: String? = nil
    ) {
        self.id = id
        self.patientID = patientID
        self.medicalRecordID = medicalRecordID
        self.diagnosisID = diagnosisID
        self.createdAt = Date()
        self.updatedAt = Date()
        self.medicationName = medicationName
        self.dosage = dosage
        self.frequency = frequency
        self.route = route
        self.startDate = startDate
        self.endDate = endDate
        self.quantity = quantity
        self.refills = refills
        self.status = .active
        self.instructions = instructions
        self.syncStatus = .pending
    }
}

enum PrescriptionFrequency: String, Codable, CaseIterable {
    case onceDaily = "once_daily"
    case twiceDaily = "twice_daily"
    case threeTimesDaily = "three_times_daily"
    case asNeeded = "as_needed"
    case custom

    var displayName: String {
        switch self {
        case .onceDaily: return "1 fois par jour"
        case .twiceDaily: return "2 fois par jour"
        case .threeTimesDaily: return "3 fois par jour"
        case .asNeeded: return "Si besoin"
        case .custom: return "Personnalisé"
        }
    }
}

enum MedicationRoute: String, Codable, CaseIterable {
    case oral
    case topical
    case injection
    case inhalation
    case other

    var displayName: String {
        switch self {
        case .oral: return "Oral"
        case .topical: return "Topique"
        case .injection: return "Injection"
        case .inhalation: return "Inhalation"
        case .other: return "Autre"
        }
    }
}

enum PrescriptionStatus: String, Codable, CaseIterable {
    case active
    case completed
    case discontinued
    case onHold = "on_hold"

    var displayName: String {
        switch self {
        case .active: return "Actif"
        case .completed: return "Terminé"
        case .discontinued: return "Arrêté"
        case .onHold: return "Suspendu"
        }
    }
}
