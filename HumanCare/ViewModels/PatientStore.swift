import SwiftUI
import Combine

/// Observable store for patient data
@MainActor
final class PatientStore: ObservableObject {

    // MARK: - Published Properties

    @Published var patients: [Patient] = []
    @Published var isLoading = false
    @Published var error: String?

    // MARK: - Singleton

    static let shared = PatientStore()

    private init() {
        // Load sample data for development
        loadSampleData()
    }

    // MARK: - CRUD Operations

    func addPatient(_ patient: Patient) {
        patients.append(patient)
        patients.sort { $0.lastName < $1.lastName }
    }

    func updatePatient(_ patient: Patient) {
        if let index = patients.firstIndex(where: { $0.id == patient.id }) {
            var updated = patient
            updated.updatedAt = Date()
            patients[index] = updated
        }
    }

    func deletePatient(id: UUID) {
        patients.removeAll { $0.id == id }
    }

    func patient(for id: UUID) -> Patient? {
        patients.first { $0.id == id }
    }

    // MARK: - Search

    func search(query: String) -> [Patient] {
        guard !query.isEmpty else { return patients }
        let lowercased = query.lowercased()
        return patients.filter { patient in
            patient.firstName.lowercased().contains(lowercased) ||
            patient.lastName.lowercased().contains(lowercased) ||
            (patient.email?.lowercased().contains(lowercased) ?? false) ||
            (patient.phonePrimary?.contains(query) ?? false)
        }
    }

    // MARK: - Sample Data

    private func loadSampleData() {
        patients = [
            Patient(
                firstName: "Marie",
                lastName: "Dupont",
                birthDate: Calendar.current.date(byAdding: .year, value: -45, to: Date()),
                gender: .female,
                email: "marie.dupont@email.fr",
                phonePrimary: "06 12 34 56 78",
                addressLine1: "12 Rue de la Paix",
                city: "Paris",
                postalCode: "75001",
                bloodType: .aPositive,
                allergies: ["Pénicilline"],
                insuranceProvider: "CPAM",
                insuranceNumber: "1 85 12 75 108 123 45"
            ),
            Patient(
                firstName: "Jean",
                lastName: "Martin",
                birthDate: Calendar.current.date(byAdding: .year, value: -62, to: Date()),
                gender: .male,
                email: "jean.martin@email.fr",
                phonePrimary: "06 98 76 54 32",
                addressLine1: "45 Avenue Victor Hugo",
                city: "Lyon",
                postalCode: "69001",
                bloodType: .oNegative,
                chronicConditions: ["Diabète type 2", "Hypertension"],
                insuranceProvider: "MGEN"
            ),
            Patient(
                firstName: "Sophie",
                lastName: "Bernard",
                birthDate: Calendar.current.date(byAdding: .year, value: -33, to: Date()),
                gender: .female,
                phonePrimary: "07 11 22 33 44",
                city: "Marseille",
                postalCode: "13001"
            ),
            Patient(
                firstName: "Pierre",
                lastName: "Thomas",
                birthDate: Calendar.current.date(byAdding: .year, value: -28, to: Date()),
                gender: .male,
                email: "p.thomas@email.fr",
                phonePrimary: "06 55 44 33 22"
            ),
            Patient(
                firstName: "Claire",
                lastName: "Robert",
                birthDate: Calendar.current.date(byAdding: .year, value: -51, to: Date()),
                gender: .female,
                email: "claire.robert@email.fr",
                phonePrimary: "06 77 88 99 00",
                addressLine1: "8 Place Bellecour",
                city: "Lyon",
                postalCode: "69002",
                bloodType: .bPositive,
                allergies: ["Aspirine", "Latex"],
                emergencyContactName: "Marc Robert",
                emergencyContactPhone: "06 11 22 33 44"
            ),
        ]
    }
}

/// Observable store for appointments
@MainActor
final class AppointmentStore: ObservableObject {

    @Published var appointments: [Appointment] = []

    static let shared = AppointmentStore()

    private init() {
        loadSampleData()
    }

    func appointments(for patientID: UUID) -> [Appointment] {
        appointments.filter { $0.patientID == patientID }
            .sorted { $0.startTime > $1.startTime }
    }

    func addAppointment(_ appointment: Appointment) {
        appointments.append(appointment)
    }

    func updateAppointment(_ appointment: Appointment) {
        if let index = appointments.firstIndex(where: { $0.id == appointment.id }) {
            var updated = appointment
            updated.updatedAt = Date()
            appointments[index] = updated
        }
    }

    func deleteAppointment(id: UUID) {
        appointments.removeAll { $0.id == id }
    }

    private func loadSampleData() {
        guard let firstPatient = PatientStore.shared.patients.first else { return }

        let calendar = Calendar.current
        let today = Date()

        appointments = [
            Appointment(
                patientID: firstPatient.id,
                startTime: calendar.date(byAdding: .day, value: 1, to: today)!,
                endTime: calendar.date(byAdding: .hour, value: 1, to: calendar.date(byAdding: .day, value: 1, to: today)!)!,
                type: .consultation,
                status: .scheduled,
                reason: "Consultation de suivi"
            ),
            Appointment(
                patientID: firstPatient.id,
                startTime: calendar.date(byAdding: .day, value: -7, to: today)!,
                endTime: calendar.date(byAdding: .minute, value: 30, to: calendar.date(byAdding: .day, value: -7, to: today)!)!,
                type: .followUp,
                status: .completed,
                reason: "Contrôle tension"
            ),
        ]
    }
}

/// Observable store for medical records
@MainActor
final class MedicalRecordStore: ObservableObject {

    @Published var records: [MedicalRecord] = []
    @Published var diagnoses: [Diagnosis] = []
    @Published var prescriptions: [Prescription] = []

    static let shared = MedicalRecordStore()

    private init() {}

    func records(for patientID: UUID) -> [MedicalRecord] {
        records.filter { $0.patientID == patientID }
            .sorted { $0.visitDate > $1.visitDate }
    }

    func diagnoses(for patientID: UUID) -> [Diagnosis] {
        diagnoses.filter { $0.patientID == patientID }
    }

    func prescriptions(for patientID: UUID) -> [Prescription] {
        prescriptions.filter { $0.patientID == patientID }
    }

    func addRecord(_ record: MedicalRecord) {
        records.append(record)
    }

    func addDiagnosis(_ diagnosis: Diagnosis) {
        diagnoses.append(diagnosis)
    }

    func addPrescription(_ prescription: Prescription) {
        prescriptions.append(prescription)
    }
}
