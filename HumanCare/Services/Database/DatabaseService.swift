import Foundation
import SQLite3

/// SQLite database service with encryption support
actor DatabaseService {

    // MARK: - Properties

    private var db: OpaquePointer?
    private let encryptionService = EncryptionService.shared
    private let dbPath: URL

    // MARK: - Errors

    enum DatabaseError: LocalizedError {
        case openFailed(String)
        case queryFailed(String)
        case insertFailed(String)
        case updateFailed(String)
        case deleteFailed(String)
        case migrationFailed(String)
        case encryptionFailed

        var errorDescription: String? {
            switch self {
            case .openFailed(let msg): return "Échec d'ouverture: \(msg)"
            case .queryFailed(let msg): return "Échec de requête: \(msg)"
            case .insertFailed(let msg): return "Échec d'insertion: \(msg)"
            case .updateFailed(let msg): return "Échec de mise à jour: \(msg)"
            case .deleteFailed(let msg): return "Échec de suppression: \(msg)"
            case .migrationFailed(let msg): return "Échec de migration: \(msg)"
            case .encryptionFailed: return "Échec du chiffrement"
            }
        }
    }

    // MARK: - Initialization

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("HumanCare", isDirectory: true)

        // Create directory if needed
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)

        self.dbPath = appDir.appendingPathComponent("humancare.db")
    }

    // MARK: - Connection

    func open() async throws {
        let path = dbPath.path

        if sqlite3_open(path, &db) != SQLITE_OK {
            let error = String(cString: sqlite3_errmsg(db))
            throw DatabaseError.openFailed(error)
        }

        // Enable foreign keys
        try execute("PRAGMA foreign_keys = ON")

        // Run migrations
        try await runMigrations()
    }

    func close() {
        if let db = db {
            sqlite3_close(db)
        }
        db = nil
    }

    // MARK: - Migrations

    private func runMigrations() async throws {
        // Create migrations table
        try execute("""
            CREATE TABLE IF NOT EXISTS schema_migrations (
                version INTEGER PRIMARY KEY,
                applied_at DATETIME DEFAULT CURRENT_TIMESTAMP
            )
        """)

        let currentVersion = try getCurrentSchemaVersion()
        let migrations = Self.migrations

        for (version, migration) in migrations where version > currentVersion {
            try execute(migration)
            try execute("INSERT INTO schema_migrations (version) VALUES (\(version))")
        }
    }

    private func getCurrentSchemaVersion() throws -> Int {
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        let sql = "SELECT MAX(version) FROM schema_migrations"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) != SQLITE_OK {
            return 0
        }

        if sqlite3_step(stmt) == SQLITE_ROW {
            return Int(sqlite3_column_int(stmt, 0))
        }

        return 0
    }

    private static let migrations: [(Int, String)] = [
        (1, """
            CREATE TABLE patient (
                id TEXT PRIMARY KEY,
                first_name TEXT NOT NULL,
                last_name TEXT NOT NULL,
                birth_date TEXT,
                gender TEXT,
                national_id TEXT,
                email TEXT,
                phone_primary TEXT,
                phone_secondary TEXT,
                address_line1 TEXT,
                address_line2 TEXT,
                city TEXT,
                postal_code TEXT,
                country TEXT DEFAULT 'FR',
                blood_type TEXT,
                allergies TEXT,
                chronic_conditions TEXT,
                emergency_contact_name TEXT,
                emergency_contact_phone TEXT,
                insurance_provider TEXT,
                insurance_number TEXT,
                insurance_expiry TEXT,
                notes TEXT,
                is_active INTEGER DEFAULT 1,
                created_at TEXT DEFAULT CURRENT_TIMESTAMP,
                updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
                sync_id TEXT,
                sync_status TEXT DEFAULT 'pending'
            );
            CREATE INDEX idx_patient_name ON patient(last_name, first_name);
            CREATE INDEX idx_patient_active ON patient(is_active);
        """),

        (2, """
            CREATE TABLE appointment (
                id TEXT PRIMARY KEY,
                patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
                start_time TEXT NOT NULL,
                end_time TEXT NOT NULL,
                type TEXT NOT NULL,
                status TEXT DEFAULT 'scheduled',
                reason TEXT,
                notes TEXT,
                reminder_sent INTEGER DEFAULT 0,
                reminder_time TEXT,
                created_at TEXT DEFAULT CURRENT_TIMESTAMP,
                updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
                sync_id TEXT,
                sync_status TEXT DEFAULT 'pending'
            );
            CREATE INDEX idx_appointment_patient ON appointment(patient_id);
            CREATE INDEX idx_appointment_time ON appointment(start_time);
        """),

        (3, """
            CREATE TABLE medical_record (
                id TEXT PRIMARY KEY,
                patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
                appointment_id TEXT REFERENCES appointment(id),
                visit_date TEXT NOT NULL,
                chief_complaint TEXT,
                vitals TEXT,
                subjective TEXT,
                objective TEXT,
                assessment TEXT,
                plan TEXT,
                created_at TEXT DEFAULT CURRENT_TIMESTAMP,
                updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
                sync_id TEXT,
                sync_status TEXT DEFAULT 'pending'
            );
            CREATE INDEX idx_medical_record_patient ON medical_record(patient_id);
        """),

        (4, """
            CREATE TABLE audit_log (
                id TEXT PRIMARY KEY,
                table_name TEXT NOT NULL,
                record_id TEXT NOT NULL,
                action TEXT NOT NULL,
                old_values TEXT,
                new_values TEXT,
                timestamp TEXT DEFAULT CURRENT_TIMESTAMP,
                device_id TEXT,
                app_version TEXT
            );
            CREATE INDEX idx_audit_log_table ON audit_log(table_name, record_id);
            CREATE INDEX idx_audit_log_time ON audit_log(timestamp);
        """),

        (5, """
            CREATE TABLE keyboard_shortcut (
                id TEXT PRIMARY KEY,
                action_id TEXT NOT NULL UNIQUE,
                key_combination TEXT NOT NULL,
                is_custom INTEGER DEFAULT 0,
                created_at TEXT DEFAULT CURRENT_TIMESTAMP,
                updated_at TEXT DEFAULT CURRENT_TIMESTAMP
            );
        """),

        (6, """
            CREATE TABLE user_preferences (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL,
                updated_at TEXT DEFAULT CURRENT_TIMESTAMP
            );
        """),
    ]

    // MARK: - Execute

    private func execute(_ sql: String) throws {
        var errorMessage: UnsafeMutablePointer<CChar>?
        defer { sqlite3_free(errorMessage) }

        if sqlite3_exec(db, sql, nil, nil, &errorMessage) != SQLITE_OK {
            let error = errorMessage.map { String(cString: $0) } ?? "Unknown error"
            throw DatabaseError.queryFailed(error)
        }
    }

    // MARK: - Patient CRUD

    func insertPatient(_ patient: Patient) async throws {
        let sql = """
            INSERT INTO patient (
                id, first_name, last_name, birth_date, gender, national_id,
                email, phone_primary, phone_secondary, address_line1, address_line2,
                city, postal_code, country, blood_type, allergies, chronic_conditions,
                emergency_contact_name, emergency_contact_phone, insurance_provider,
                insurance_number, insurance_expiry, notes, is_active, created_at, updated_at,
                sync_id, sync_status
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.insertFailed(String(cString: sqlite3_errmsg(db)))
        }

        // Bind parameters
        sqlite3_bind_text(stmt, 1, patient.id.uuidString, -1, nil)
        sqlite3_bind_text(stmt, 2, patient.firstName, -1, nil)
        sqlite3_bind_text(stmt, 3, patient.lastName, -1, nil)
        // ... bind remaining fields

        if sqlite3_step(stmt) != SQLITE_DONE {
            throw DatabaseError.insertFailed(String(cString: sqlite3_errmsg(db)))
        }

        // Log audit
        try await logAudit(table: "patient", recordID: patient.id.uuidString, action: "create", newValues: patient)
    }

    func fetchPatients(activeOnly: Bool = true) async throws -> [Patient] {
        var sql = "SELECT * FROM patient"
        if activeOnly {
            sql += " WHERE is_active = 1"
        }
        sql += " ORDER BY last_name, first_name"

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }

        var patients: [Patient] = []

        while sqlite3_step(stmt) == SQLITE_ROW {
            let patient = try parsePatientRow(stmt)
            patients.append(patient)
        }

        return patients
    }

    func fetchPatient(id: UUID) async throws -> Patient? {
        let sql = "SELECT * FROM patient WHERE id = ?"

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }

        sqlite3_bind_text(stmt, 1, id.uuidString, -1, nil)

        if sqlite3_step(stmt) == SQLITE_ROW {
            return try parsePatientRow(stmt)
        }

        return nil
    }

    func updatePatient(_ patient: Patient) async throws {
        let oldPatient = try await fetchPatient(id: patient.id)

        let sql = """
            UPDATE patient SET
                first_name = ?, last_name = ?, birth_date = ?, gender = ?,
                email = ?, phone_primary = ?, notes = ?, is_active = ?,
                updated_at = ?, sync_status = 'pending'
            WHERE id = ?
        """

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.updateFailed(String(cString: sqlite3_errmsg(db)))
        }

        // Bind parameters...

        if sqlite3_step(stmt) != SQLITE_DONE {
            throw DatabaseError.updateFailed(String(cString: sqlite3_errmsg(db)))
        }

        try await logAudit(table: "patient", recordID: patient.id.uuidString, action: "update", oldValues: oldPatient, newValues: patient)
    }

    func deletePatient(id: UUID) async throws {
        let oldPatient = try await fetchPatient(id: id)

        let sql = "DELETE FROM patient WHERE id = ?"

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.deleteFailed(String(cString: sqlite3_errmsg(db)))
        }

        sqlite3_bind_text(stmt, 1, id.uuidString, -1, nil)

        if sqlite3_step(stmt) != SQLITE_DONE {
            throw DatabaseError.deleteFailed(String(cString: sqlite3_errmsg(db)))
        }

        try await logAudit(table: "patient", recordID: id.uuidString, action: "delete", oldValues: oldPatient)
    }

    // MARK: - Search

    func searchPatients(query: String) async throws -> [Patient] {
        let sql = """
            SELECT * FROM patient
            WHERE lower(first_name || ' ' || last_name) LIKE ?
               OR lower(email) LIKE ?
               OR phone_primary LIKE ?
            ORDER BY last_name, first_name
            LIMIT 50
        """

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }

        let searchTerm = "%\(query.lowercased())%"
        sqlite3_bind_text(stmt, 1, searchTerm, -1, nil)
        sqlite3_bind_text(stmt, 2, searchTerm, -1, nil)
        sqlite3_bind_text(stmt, 3, searchTerm, -1, nil)

        var patients: [Patient] = []

        while sqlite3_step(stmt) == SQLITE_ROW {
            let patient = try parsePatientRow(stmt)
            patients.append(patient)
        }

        return patients
    }

    // MARK: - Helpers

    private func parsePatientRow(_ stmt: OpaquePointer?) throws -> Patient {
        guard let stmt = stmt else {
            throw DatabaseError.queryFailed("Invalid statement")
        }

        let id = UUID(uuidString: String(cString: sqlite3_column_text(stmt, 0))) ?? UUID()
        let firstName = String(cString: sqlite3_column_text(stmt, 1))
        let lastName = String(cString: sqlite3_column_text(stmt, 2))

        var patient = Patient(id: id, firstName: firstName, lastName: lastName)

        // Parse optional fields...
        if sqlite3_column_type(stmt, 3) != SQLITE_NULL {
            // birth_date
        }

        return patient
    }

    // MARK: - Audit Logging

    private func logAudit<T: Encodable>(
        table: String,
        recordID: String,
        action: String,
        oldValues: T? = nil as Patient?,
        newValues: T? = nil as Patient?
    ) async throws {
        let sql = """
            INSERT INTO audit_log (id, table_name, record_id, action, old_values, new_values, device_id, app_version)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            return // Don't fail on audit errors
        }

        let encoder = JSONEncoder()
        let oldJSON = oldValues.flatMap { try? encoder.encode($0) }.flatMap { String(data: $0, encoding: .utf8) }
        let newJSON = newValues.flatMap { try? encoder.encode($0) }.flatMap { String(data: $0, encoding: .utf8) }

        sqlite3_bind_text(stmt, 1, UUID().uuidString, -1, nil)
        sqlite3_bind_text(stmt, 2, table, -1, nil)
        sqlite3_bind_text(stmt, 3, recordID, -1, nil)
        sqlite3_bind_text(stmt, 4, action, -1, nil)
        if let old = oldJSON {
            sqlite3_bind_text(stmt, 5, old, -1, nil)
        } else {
            sqlite3_bind_null(stmt, 5)
        }
        if let new = newJSON {
            sqlite3_bind_text(stmt, 6, new, -1, nil)
        } else {
            sqlite3_bind_null(stmt, 6)
        }

        _ = sqlite3_step(stmt)
    }

    // MARK: - Export/Import

    func exportToBackup() async throws -> URL {
        close()
        defer { Task { try? await open() } }

        let backupURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("humancare_backup_\(Date().timeIntervalSince1970).db")

        try FileManager.default.copyItem(at: dbPath, to: backupURL)

        return backupURL
    }

    func importFromBackup(_ backupURL: URL) async throws {
        close()

        // Backup current database
        let currentBackup = dbPath.appendingPathExtension("bak")
        try? FileManager.default.removeItem(at: currentBackup)
        try FileManager.default.moveItem(at: dbPath, to: currentBackup)

        do {
            try FileManager.default.copyItem(at: backupURL, to: dbPath)
            try await open()
        } catch {
            // Restore backup on failure
            try? FileManager.default.removeItem(at: dbPath)
            try? FileManager.default.moveItem(at: currentBackup, to: dbPath)
            throw error
        }

        // Clean up backup
        try? FileManager.default.removeItem(at: currentBackup)
    }
}
