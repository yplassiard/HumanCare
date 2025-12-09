import Foundation
import CloudKit
import Combine

/// Manages iCloud sync for patient data
@MainActor
final class iCloudSyncService: ObservableObject {

    // MARK: - Constants

    private let containerIdentifier = "iCloud.com.humancare.app"
    private let subscriptionID = "patient-changes"

    // MARK: - Published State

    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncError: Error?
    @Published var isCloudAvailable = false

    // MARK: - Private Properties

    private lazy var container = CKContainer(identifier: containerIdentifier)
    private lazy var privateDatabase = container.privateCloudDatabase
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Errors

    enum SyncError: LocalizedError {
        case cloudUnavailable
        case accountNotFound
        case networkUnavailable
        case quotaExceeded
        case permissionDenied
        case recordNotFound
        case conflict(serverRecord: CKRecord)

        var errorDescription: String? {
            switch self {
            case .cloudUnavailable: return "iCloud n'est pas disponible"
            case .accountNotFound: return "Aucun compte iCloud connecté"
            case .networkUnavailable: return "Pas de connexion réseau"
            case .quotaExceeded: return "Quota iCloud dépassé"
            case .permissionDenied: return "Permission iCloud refusée"
            case .recordNotFound: return "Enregistrement non trouvé"
            case .conflict: return "Conflit de synchronisation"
            }
        }
    }

    // MARK: - Initialization

    init() {
        checkCloudStatus()
    }

    // MARK: - Cloud Status

    func checkCloudStatus() {
        container.accountStatus { [weak self] status, error in
            Task { @MainActor in
                switch status {
                case .available:
                    self?.isCloudAvailable = true
                case .noAccount:
                    self?.isCloudAvailable = false
                    self?.syncError = SyncError.accountNotFound
                case .restricted, .couldNotDetermine, .temporarilyUnavailable:
                    self?.isCloudAvailable = false
                    self?.syncError = SyncError.cloudUnavailable
                @unknown default:
                    self?.isCloudAvailable = false
                }
            }
        }
    }

    // MARK: - Sync Operations

    /// Sync all pending changes
    func syncAll() async throws {
        guard isCloudAvailable else {
            throw SyncError.cloudUnavailable
        }

        isSyncing = true
        defer { isSyncing = false }

        do {
            // 1. Push local changes to cloud
            try await pushPendingChanges()

            // 2. Pull remote changes
            try await pullRemoteChanges()

            lastSyncDate = Date()
            syncError = nil
        } catch {
            syncError = error
            throw error
        }
    }

    /// Push local pending changes to iCloud
    private func pushPendingChanges() async throws {
        // Get records with syncStatus = .pending from local database
        // Convert to CKRecords and save

        // This would interface with DatabaseService to get pending records
        // For now, placeholder implementation

        let recordsToSave: [CKRecord] = []
        let recordIDsToDelete: [CKRecord.ID] = []

        let modifyOperation = CKModifyRecordsOperation(
            recordsToSave: recordsToSave,
            recordIDsToDelete: recordIDsToDelete
        )

        modifyOperation.savePolicy = .changedKeys
        modifyOperation.qualityOfService = .userInitiated

        try await privateDatabase.modifyRecords(
            saving: recordsToSave,
            deleting: recordIDsToDelete
        )
    }

    /// Pull remote changes from iCloud
    private func pullRemoteChanges() async throws {
        // Fetch changes since last sync token
        // Apply to local database

        // This would use CKFetchRecordZoneChangesOperation
        // For now, placeholder implementation
    }

    // MARK: - Record Types

    enum RecordType: String {
        case patient = "Patient"
        case appointment = "Appointment"
        case medicalRecord = "MedicalRecord"
        case diagnosis = "Diagnosis"
        case treatment = "Treatment"
        case prescription = "Prescription"
        case invoice = "Invoice"
    }

    // MARK: - Patient Sync

    func savePatient(_ patient: Patient) async throws {
        let record = patientToRecord(patient)
        try await privateDatabase.save(record)
    }

    func fetchPatient(id: UUID) async throws -> Patient? {
        let recordID = CKRecord.ID(recordName: id.uuidString)
        do {
            let record = try await privateDatabase.record(for: recordID)
            return recordToPatient(record)
        } catch {
            if case CKError.unknownItem = error {
                return nil
            }
            throw error
        }
    }

    // MARK: - Record Conversion

    private func patientToRecord(_ patient: Patient) -> CKRecord {
        let recordID = CKRecord.ID(recordName: patient.id.uuidString)
        let record = CKRecord(recordType: RecordType.patient.rawValue, recordID: recordID)

        record["firstName"] = patient.firstName
        record["lastName"] = patient.lastName
        record["birthDate"] = patient.birthDate
        record["gender"] = patient.gender?.rawValue
        record["email"] = patient.email
        record["phonePrimary"] = patient.phonePrimary
        record["phoneSecondary"] = patient.phoneSecondary
        record["addressLine1"] = patient.addressLine1
        record["addressLine2"] = patient.addressLine2
        record["city"] = patient.city
        record["postalCode"] = patient.postalCode
        record["country"] = patient.country
        record["bloodType"] = patient.bloodType?.rawValue
        record["allergies"] = patient.allergies as NSArray
        record["chronicConditions"] = patient.chronicConditions as NSArray
        record["emergencyContactName"] = patient.emergencyContactName
        record["emergencyContactPhone"] = patient.emergencyContactPhone
        record["insuranceProvider"] = patient.insuranceProvider
        record["insuranceNumber"] = patient.insuranceNumber
        record["insuranceExpiry"] = patient.insuranceExpiry
        record["notes"] = patient.notes
        record["isActive"] = patient.isActive ? 1 : 0
        record["createdAt"] = patient.createdAt
        record["updatedAt"] = patient.updatedAt

        return record
    }

    private func recordToPatient(_ record: CKRecord) -> Patient {
        var patient = Patient(
            id: UUID(uuidString: record.recordID.recordName) ?? UUID(),
            firstName: record["firstName"] as? String ?? "",
            lastName: record["lastName"] as? String ?? ""
        )

        patient.birthDate = record["birthDate"] as? Date
        if let genderRaw = record["gender"] as? String {
            patient.gender = Gender(rawValue: genderRaw)
        }
        patient.email = record["email"] as? String
        patient.phonePrimary = record["phonePrimary"] as? String
        patient.phoneSecondary = record["phoneSecondary"] as? String
        patient.addressLine1 = record["addressLine1"] as? String
        patient.addressLine2 = record["addressLine2"] as? String
        patient.city = record["city"] as? String
        patient.postalCode = record["postalCode"] as? String
        patient.country = record["country"] as? String ?? "FR"
        if let bloodTypeRaw = record["bloodType"] as? String {
            patient.bloodType = BloodType(rawValue: bloodTypeRaw)
        }
        patient.allergies = record["allergies"] as? [String] ?? []
        patient.chronicConditions = record["chronicConditions"] as? [String] ?? []
        patient.emergencyContactName = record["emergencyContactName"] as? String
        patient.emergencyContactPhone = record["emergencyContactPhone"] as? String
        patient.insuranceProvider = record["insuranceProvider"] as? String
        patient.insuranceNumber = record["insuranceNumber"] as? String
        patient.insuranceExpiry = record["insuranceExpiry"] as? Date
        patient.notes = record["notes"] as? String
        patient.isActive = (record["isActive"] as? Int ?? 1) == 1
        patient.createdAt = record["createdAt"] as? Date ?? Date()
        patient.updatedAt = record["updatedAt"] as? Date ?? Date()
        patient.syncID = record.recordID.recordName
        patient.syncStatus = .synced

        return patient
    }

    // MARK: - Subscriptions

    func setupSubscription() async throws {
        let subscription = CKDatabaseSubscription(subscriptionID: subscriptionID)

        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true

        subscription.notificationInfo = notificationInfo

        try await privateDatabase.save(subscription)
    }

    // MARK: - Conflict Resolution

    /// Resolve sync conflict - server wins by default
    func resolveConflict(
        localRecord: CKRecord,
        serverRecord: CKRecord,
        strategy: ConflictResolutionStrategy = .serverWins
    ) -> CKRecord {
        switch strategy {
        case .serverWins:
            return serverRecord
        case .localWins:
            // Copy local values to server record (preserving server's change token)
            for key in localRecord.allKeys() {
                serverRecord[key] = localRecord[key]
            }
            return serverRecord
        case .merge:
            // Use most recent modification date per field
            // This would require tracking per-field modification dates
            return serverRecord
        }
    }

    enum ConflictResolutionStrategy {
        case serverWins
        case localWins
        case merge
    }
}

// MARK: - Backup Export/Import

extension iCloudSyncService {

    /// Export database to iCloud Drive
    func exportToiCloudDrive(backupData: Data, filename: String) async throws -> URL {
        let fileManager = FileManager.default

        guard let iCloudURL = fileManager.url(forUbiquityContainerIdentifier: nil)?
            .appendingPathComponent("Documents")
            .appendingPathComponent("Backups") else {
            throw SyncError.cloudUnavailable
        }

        // Create directory if needed
        try fileManager.createDirectory(at: iCloudURL, withIntermediateDirectories: true)

        let fileURL = iCloudURL.appendingPathComponent(filename)
        try backupData.write(to: fileURL)

        return fileURL
    }

    /// List available backups in iCloud Drive
    func listBackups() async throws -> [URL] {
        let fileManager = FileManager.default

        guard let iCloudURL = fileManager.url(forUbiquityContainerIdentifier: nil)?
            .appendingPathComponent("Documents")
            .appendingPathComponent("Backups") else {
            throw SyncError.cloudUnavailable
        }

        let contents = try fileManager.contentsOfDirectory(
            at: iCloudURL,
            includingPropertiesForKeys: [.creationDateKey],
            options: .skipsHiddenFiles
        )

        return contents.filter { $0.pathExtension == "hcbackup" }
            .sorted { url1, url2 in
                let date1 = (try? url1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
                let date2 = (try? url2.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
                return date1 > date2
            }
    }
}
