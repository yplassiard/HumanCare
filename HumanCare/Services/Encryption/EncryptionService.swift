import Foundation
import CryptoKit
import Security

/// Manages data encryption using AES-256-GCM
actor EncryptionService {

    // MARK: - Constants

    private static let keychainServiceName = "com.humancare.encryption"
    private static let keychainKeyName = "database-key"

    // MARK: - Errors

    enum EncryptionError: LocalizedError {
        case keyGenerationFailed
        case keyStorageFailed
        case keyRetrievalFailed
        case encryptionFailed
        case decryptionFailed
        case invalidData

        var errorDescription: String? {
            switch self {
            case .keyGenerationFailed: return "Échec de la génération de la clé"
            case .keyStorageFailed: return "Échec du stockage de la clé"
            case .keyRetrievalFailed: return "Échec de la récupération de la clé"
            case .encryptionFailed: return "Échec du chiffrement"
            case .decryptionFailed: return "Échec du déchiffrement"
            case .invalidData: return "Données invalides"
            }
        }
    }

    // MARK: - Singleton

    static let shared = EncryptionService()

    private init() {}

    // MARK: - Key Management

    /// Get or create the encryption key
    func getOrCreateKey() async throws -> SymmetricKey {
        // Try to retrieve existing key
        if let keyData = try? retrieveKeyFromKeychain() {
            return SymmetricKey(data: keyData)
        }

        // Generate new key
        let key = SymmetricKey(size: .bits256)
        try storeKeyInKeychain(key)
        return key
    }

    /// Generate a new encryption key (for password-based encryption)
    func deriveKey(from password: String, salt: Data) -> SymmetricKey {
        let passwordData = Data(password.utf8)
        let derivedKey = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: passwordData),
            salt: salt,
            info: Data("HumanCare".utf8),
            outputByteCount: 32
        )
        return derivedKey
    }

    /// Generate random salt
    func generateSalt() -> Data {
        var salt = Data(count: 32)
        _ = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }
        return salt
    }

    // MARK: - Keychain Operations

    private func storeKeyInKeychain(_ key: SymmetricKey) throws {
        let keyData = key.withUnsafeBytes { Data($0) }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainServiceName,
            kSecAttrAccount as String: Self.keychainKeyName,
            kSecValueData as String: keyData,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // Delete any existing key first
        SecItemDelete(query as CFDictionary)

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw EncryptionError.keyStorageFailed
        }
    }

    private func retrieveKeyFromKeychain() throws -> Data {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainServiceName,
            kSecAttrAccount as String: Self.keychainKeyName,
            kSecReturnData as String: true
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess, let data = result as? Data else {
            throw EncryptionError.keyRetrievalFailed
        }

        return data
    }

    func deleteKey() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainServiceName,
            kSecAttrAccount as String: Self.keychainKeyName
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw EncryptionError.keyStorageFailed
        }
    }

    // MARK: - Encryption/Decryption

    /// Encrypt data using AES-256-GCM
    func encrypt(_ data: Data, using key: SymmetricKey) throws -> Data {
        do {
            let sealedBox = try AES.GCM.seal(data, using: key)
            guard let combined = sealedBox.combined else {
                throw EncryptionError.encryptionFailed
            }
            return combined
        } catch {
            throw EncryptionError.encryptionFailed
        }
    }

    /// Decrypt data using AES-256-GCM
    func decrypt(_ data: Data, using key: SymmetricKey) throws -> Data {
        do {
            let sealedBox = try AES.GCM.SealedBox(combined: data)
            let decryptedData = try AES.GCM.open(sealedBox, using: key)
            return decryptedData
        } catch {
            throw EncryptionError.decryptionFailed
        }
    }

    /// Encrypt a string
    func encrypt(_ string: String, using key: SymmetricKey) throws -> Data {
        guard let data = string.data(using: .utf8) else {
            throw EncryptionError.invalidData
        }
        return try encrypt(data, using: key)
    }

    /// Decrypt to string
    func decryptToString(_ data: Data, using key: SymmetricKey) throws -> String {
        let decryptedData = try decrypt(data, using: key)
        guard let string = String(data: decryptedData, encoding: .utf8) else {
            throw EncryptionError.invalidData
        }
        return string
    }

    // MARK: - File Encryption

    /// Encrypt file at path
    func encryptFile(at sourcePath: URL, to destinationPath: URL, using key: SymmetricKey) throws {
        let data = try Data(contentsOf: sourcePath)
        let encryptedData = try encrypt(data, using: key)
        try encryptedData.write(to: destinationPath)
    }

    /// Decrypt file at path
    func decryptFile(at sourcePath: URL, to destinationPath: URL, using key: SymmetricKey) throws {
        let data = try Data(contentsOf: sourcePath)
        let decryptedData = try decrypt(data, using: key)
        try decryptedData.write(to: destinationPath)
    }

    // MARK: - Hashing

    /// Hash data using SHA-256
    func hash(_ data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// Hash string using SHA-256
    func hash(_ string: String) -> String {
        guard let data = string.data(using: .utf8) else { return "" }
        return hash(data)
    }
}

// MARK: - Backup Encryption

extension EncryptionService {

    /// Create an encrypted backup package
    func createEncryptedBackup(
        databasePath: URL,
        documentsPath: URL?,
        password: String
    ) async throws -> Data {
        let salt = generateSalt()
        let key = deriveKey(from: password, salt: salt)

        // Read database
        let dbData = try Data(contentsOf: databasePath)

        // Create backup structure
        var backup = BackupPackage(
            version: 1,
            salt: salt,
            createdAt: Date()
        )

        // Encrypt database
        backup.encryptedDatabase = try encrypt(dbData, using: key)

        // Encrypt documents if present
        if let docsPath = documentsPath {
            // In real implementation, zip documents first
            let docsData = try Data(contentsOf: docsPath)
            backup.encryptedDocuments = try encrypt(docsData, using: key)
        }

        // Encode and return
        return try JSONEncoder().encode(backup)
    }

    /// Restore from encrypted backup
    func restoreFromBackup(
        _ backupData: Data,
        password: String,
        databaseDestination: URL,
        documentsDestination: URL?
    ) async throws {
        let backup = try JSONDecoder().decode(BackupPackage.self, from: backupData)
        let key = deriveKey(from: password, salt: backup.salt)

        // Decrypt and write database
        let dbData = try decrypt(backup.encryptedDatabase, using: key)
        try dbData.write(to: databaseDestination)

        // Decrypt and write documents if present
        if let encryptedDocs = backup.encryptedDocuments,
           let docsDestination = documentsDestination {
            let docsData = try decrypt(encryptedDocs, using: key)
            try docsData.write(to: docsDestination)
        }
    }
}

/// Backup file structure
struct BackupPackage: Codable {
    let version: Int
    let salt: Data
    let createdAt: Date
    var encryptedDatabase: Data = Data()
    var encryptedDocuments: Data?
}
