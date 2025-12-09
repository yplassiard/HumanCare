import SwiftUI

// MARK: - Patient Info Tab

struct PatientInfoTab: View {
    @Binding var patient: Patient
    @State private var isEditing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Identity Section
                DetailSection(title: "Identité", icon: "person.fill") {
                    DetailRow(label: "Nom complet", value: patient.displayName)
                    if let birthDate = patient.birthDate {
                        DetailRow(label: "Date de naissance", value: birthDate.formatted(date: .long, time: .omitted))
                        if let age = patient.age {
                            DetailRow(label: "Âge", value: "\(age) ans")
                        }
                    }
                    if let gender = patient.gender {
                        DetailRow(label: "Genre", value: gender.displayName)
                    }
                    if let nationalID = patient.nationalID, !nationalID.isEmpty {
                        DetailRow(label: "N° Sécu", value: nationalID)
                    }
                }

                // Contact Section
                DetailSection(title: "Contact", icon: "phone.fill") {
                    if let phone = patient.phonePrimary {
                        DetailRowWithAction(label: "Téléphone", value: phone) {
                            // Could add call action
                        }
                    }
                    if let phone2 = patient.phoneSecondary {
                        DetailRow(label: "Tél. secondaire", value: phone2)
                    }
                    if let email = patient.email {
                        DetailRowWithAction(label: "Email", value: email) {
                            // Could add email action
                        }
                    }
                }

                // Address Section
                if patient.addressLine1 != nil || patient.city != nil {
                    DetailSection(title: "Adresse", icon: "location.fill") {
                        if let address = patient.formattedAddress {
                            Text(address)
                                .font(.body)
                                .accessibilityLabel("Adresse: \(address)")
                        }
                    }
                }

                // Emergency Contact Section
                if patient.emergencyContactName != nil || patient.emergencyContactPhone != nil {
                    DetailSection(title: "Contact d'urgence", icon: "exclamationmark.triangle.fill") {
                        if let name = patient.emergencyContactName {
                            DetailRow(label: "Nom", value: name)
                        }
                        if let phone = patient.emergencyContactPhone {
                            DetailRow(label: "Téléphone", value: phone)
                        }
                    }
                }

                // Insurance Section
                if patient.insuranceProvider != nil || patient.insuranceNumber != nil {
                    DetailSection(title: "Assurance", icon: "creditcard.fill") {
                        if let provider = patient.insuranceProvider {
                            DetailRow(label: "Organisme", value: provider)
                        }
                        if let number = patient.insuranceNumber {
                            DetailRow(label: "N° adhérent", value: number)
                        }
                        if let expiry = patient.insuranceExpiry {
                            DetailRow(label: "Expiration", value: expiry.formatted(date: .abbreviated, time: .omitted))
                        }
                    }
                }

                // Notes Section
                if let notes = patient.notes, !notes.isEmpty {
                    DetailSection(title: "Notes", icon: "note.text") {
                        Text(notes)
                            .font(.body)
                            .accessibilityLabel("Notes: \(notes)")
                    }
                }
            }
            .padding()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isEditing = true
                } label: {
                    Label("Modifier", systemImage: "pencil")
                }
                .accessibilityLabel("Modifier les informations du patient")
            }
        }
        .sheet(isPresented: $isEditing) {
            PatientEditorView(mode: .edit(patient)) { updatedPatient in
                patient = updatedPatient
            }
        }
    }
}

// MARK: - Patient Medical Tab

struct PatientMedicalTab: View {
    let patient: Patient
    @StateObject private var recordStore = MedicalRecordStore.shared
    @State private var showNewRecord = false
    @State private var showNewDiagnosis = false
    @State private var showNewPrescription = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Quick Medical Info
                DetailSection(title: "Informations médicales", icon: "heart.fill") {
                    if let bloodType = patient.bloodType {
                        DetailRow(label: "Groupe sanguin", value: bloodType.displayName)
                    }
                    if !patient.allergies.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Allergies")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            ForEach(patient.allergies, id: \.self) { allergy in
                                Label(allergy, systemImage: "exclamationmark.triangle")
                                    .foregroundColor(.orange)
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Allergies: \(patient.allergies.joined(separator: ", "))")
                    }
                    if !patient.chronicConditions.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Conditions chroniques")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            ForEach(patient.chronicConditions, id: \.self) { condition in
                                Label(condition, systemImage: "heart.text.square")
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Conditions chroniques: \(patient.chronicConditions.joined(separator: ", "))")
                    }
                }

                // Active Diagnoses
                DetailSection(title: "Diagnostics actifs", icon: "stethoscope") {
                    let diagnoses = recordStore.diagnoses(for: patient.id).filter { $0.status == .active || $0.status == .chronic }
                    if diagnoses.isEmpty {
                        Text("Aucun diagnostic actif")
                            .foregroundColor(.secondary)
                            .italic()
                    } else {
                        ForEach(diagnoses) { diagnosis in
                            DiagnosisRow(diagnosis: diagnosis)
                        }
                    }
                    Button {
                        showNewDiagnosis = true
                    } label: {
                        Label("Ajouter un diagnostic", systemImage: "plus")
                    }
                    .accessibilityLabel("Ajouter un nouveau diagnostic")
                }

                // Current Prescriptions
                DetailSection(title: "Prescriptions en cours", icon: "pills.fill") {
                    let prescriptions = recordStore.prescriptions(for: patient.id).filter { $0.status == .active }
                    if prescriptions.isEmpty {
                        Text("Aucune prescription active")
                            .foregroundColor(.secondary)
                            .italic()
                    } else {
                        ForEach(prescriptions) { prescription in
                            PrescriptionRow(prescription: prescription)
                        }
                    }
                    Button {
                        showNewPrescription = true
                    } label: {
                        Label("Nouvelle prescription", systemImage: "plus")
                    }
                    .accessibilityLabel("Ajouter une nouvelle prescription")
                }

                // Recent Medical Records
                DetailSection(title: "Consultations récentes", icon: "doc.text.fill") {
                    let records = recordStore.records(for: patient.id).prefix(5)
                    if records.isEmpty {
                        Text("Aucune consultation enregistrée")
                            .foregroundColor(.secondary)
                            .italic()
                    } else {
                        ForEach(Array(records)) { record in
                            MedicalRecordRow(record: record)
                        }
                    }
                    Button {
                        showNewRecord = true
                    } label: {
                        Label("Nouvelle consultation", systemImage: "plus")
                    }
                    .accessibilityLabel("Ajouter une nouvelle consultation")
                }
            }
            .padding()
        }
        .sheet(isPresented: $showNewRecord) {
            MedicalRecordEditorView(patientID: patient.id)
        }
        .sheet(isPresented: $showNewDiagnosis) {
            DiagnosisEditorView(patientID: patient.id)
        }
        .sheet(isPresented: $showNewPrescription) {
            PrescriptionEditorView(patientID: patient.id)
        }
    }
}

// MARK: - Patient Appointments Tab

struct PatientAppointmentsTab: View {
    let patient: Patient
    @StateObject private var appointmentStore = AppointmentStore.shared
    @State private var showNewAppointment = false

    var appointments: [Appointment] {
        appointmentStore.appointments(for: patient.id)
    }

    var upcomingAppointments: [Appointment] {
        appointments.filter { $0.startTime > Date() }.sorted { $0.startTime < $1.startTime }
    }

    var pastAppointments: [Appointment] {
        appointments.filter { $0.startTime <= Date() }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Upcoming
                DetailSection(title: "À venir", icon: "calendar.badge.clock") {
                    if upcomingAppointments.isEmpty {
                        Text("Aucun rendez-vous à venir")
                            .foregroundColor(.secondary)
                            .italic()
                    } else {
                        ForEach(upcomingAppointments) { appointment in
                            AppointmentRow(appointment: appointment)
                        }
                    }
                    Button {
                        showNewAppointment = true
                    } label: {
                        Label("Nouveau rendez-vous", systemImage: "plus")
                    }
                    .accessibilityLabel("Planifier un nouveau rendez-vous")
                }

                // Past
                if !pastAppointments.isEmpty {
                    DetailSection(title: "Historique", icon: "clock.arrow.circlepath") {
                        ForEach(pastAppointments) { appointment in
                            AppointmentRow(appointment: appointment)
                        }
                    }
                }
            }
            .padding()
        }
        .sheet(isPresented: $showNewAppointment) {
            AppointmentEditorView(mode: .create, patientID: patient.id)
        }
    }
}

// MARK: - Patient Documents Tab

struct PatientDocumentsTab: View {
    let patient: Patient
    @State private var showImportSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                DetailSection(title: "Documents", icon: "doc.fill") {
                    Text("Aucun document")
                        .foregroundColor(.secondary)
                        .italic()

                    Button {
                        showImportSheet = true
                    } label: {
                        Label("Importer un document", systemImage: "plus")
                    }
                    .accessibilityLabel("Importer un nouveau document")
                }
            }
            .padding()
        }
        .fileImporter(isPresented: $showImportSheet, allowedContentTypes: [.pdf, .image]) { result in
            // Handle import
        }
    }
}

// MARK: - Patient Billing Tab

struct PatientBillingTab: View {
    let patient: Patient
    @State private var showNewInvoice = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Summary
                DetailSection(title: "Résumé", icon: "eurosign.circle.fill") {
                    DetailRow(label: "Factures en attente", value: "0")
                    DetailRow(label: "Total dû", value: "0,00 €")
                }

                // Recent Invoices
                DetailSection(title: "Factures récentes", icon: "doc.text.fill") {
                    Text("Aucune facture")
                        .foregroundColor(.secondary)
                        .italic()

                    Button {
                        showNewInvoice = true
                    } label: {
                        Label("Nouvelle facture", systemImage: "plus")
                    }
                    .accessibilityLabel("Créer une nouvelle facture")
                }
            }
            .padding()
        }
        .sheet(isPresented: $showNewInvoice) {
            InvoiceEditorView(patientID: patient.id)
        }
    }
}

// MARK: - Helper Views

struct DetailSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 8) {
                content
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct DetailRowWithAction: View {
    let label: String
    let value: String
    let action: () -> Void

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Button(value) {
                action()
            }
            .buttonStyle(.plain)
            .foregroundColor(.accentColor)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct DiagnosisRow: View {
    let diagnosis: Diagnosis

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(diagnosis.description)
                    .font(.body)
                Spacer()
                Text(diagnosis.status.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.2))
                    .cornerRadius(4)
            }
            if let code = diagnosis.icd10Code {
                Text("Code: \(code)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Diagnostic: \(diagnosis.description), statut: \(diagnosis.status.displayName)")
    }
}

struct PrescriptionRow: View {
    let prescription: Prescription

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(prescription.medicationName)
                .font(.body.bold())
            Text("\(prescription.dosage) - \(prescription.frequency.displayName)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(prescription.medicationName), \(prescription.dosage), \(prescription.frequency.displayName)")
    }
}

struct MedicalRecordRow: View {
    let record: MedicalRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(record.visitDate.formatted(date: .abbreviated, time: .omitted))
                .font(.body.bold())
            if let complaint = record.chiefComplaint {
                Text(complaint)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Consultation du \(record.visitDate.formatted()), motif: \(record.chiefComplaint ?? "non précisé")")
    }
}

struct AppointmentRow: View {
    let appointment: Appointment

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(appointment.formattedDate)
                    .font(.body.bold())
                Text(appointment.formattedTime)
                    .font(.caption)
                if let reason = appointment.reason {
                    Text(reason)
                        .font(.caption)
                        .foregroundColor(.secondary)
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
        .accessibilityLabel(appointment.accessibilityLabel)
        .accessibilityValue(appointment.accessibilityValue)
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

// MARK: - Placeholder Editors

struct MedicalRecordEditorView: View {
    let patientID: UUID
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recordStore = MedicalRecordStore.shared

    @State private var visitDate = Date()
    @State private var chiefComplaint = ""
    @State private var subjective = ""
    @State private var objective = ""
    @State private var assessment = ""
    @State private var plan = ""

    // Vitals
    @State private var weightKg = ""
    @State private var heightCm = ""
    @State private var bloodPressureSystolic = ""
    @State private var bloodPressureDiastolic = ""
    @State private var heartRate = ""
    @State private var temperature = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Visite") {
                    DatePicker("Date", selection: $visitDate)
                        .accessibilityLabel("Date de la visite")
                    TextField("Motif de consultation", text: $chiefComplaint)
                        .accessibilityLabel("Motif de consultation")
                }

                Section("Signes vitaux") {
                    HStack {
                        TextField("Poids (kg)", text: $weightKg)
                            .accessibilityLabel("Poids en kilogrammes")
                        TextField("Taille (cm)", text: $heightCm)
                            .accessibilityLabel("Taille en centimètres")
                    }
                    HStack {
                        TextField("TA sys", text: $bloodPressureSystolic)
                            .accessibilityLabel("Tension artérielle systolique")
                        Text("/")
                        TextField("TA dia", text: $bloodPressureDiastolic)
                            .accessibilityLabel("Tension artérielle diastolique")
                        Text("mmHg")
                    }
                    HStack {
                        TextField("FC (bpm)", text: $heartRate)
                            .accessibilityLabel("Fréquence cardiaque")
                        TextField("Temp (°C)", text: $temperature)
                            .accessibilityLabel("Température")
                    }
                }

                Section("Notes SOAP") {
                    VStack(alignment: .leading) {
                        Text("Subjectif")
                            .font(.caption)
                        TextEditor(text: $subjective)
                            .frame(minHeight: 60)
                            .accessibilityLabel("Notes subjectives, description du patient")
                    }
                    VStack(alignment: .leading) {
                        Text("Objectif")
                            .font(.caption)
                        TextEditor(text: $objective)
                            .frame(minHeight: 60)
                            .accessibilityLabel("Notes objectives, examen clinique")
                    }
                    VStack(alignment: .leading) {
                        Text("Évaluation")
                            .font(.caption)
                        TextEditor(text: $assessment)
                            .frame(minHeight: 60)
                            .accessibilityLabel("Évaluation et diagnostic")
                    }
                    VStack(alignment: .leading) {
                        Text("Plan")
                            .font(.caption)
                        TextEditor(text: $plan)
                            .frame(minHeight: 60)
                            .accessibilityLabel("Plan de traitement")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Nouvelle consultation")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        saveRecord()
                    }
                }
            }
        }
        .frame(minWidth: 500, minHeight: 600)
    }

    private func saveRecord() {
        let vitals = Vitals(
            weightKg: Double(weightKg),
            heightCm: Double(heightCm),
            bloodPressureSystolic: Int(bloodPressureSystolic),
            bloodPressureDiastolic: Int(bloodPressureDiastolic),
            heartRate: Int(heartRate),
            temperatureCelsius: Double(temperature)
        )

        let record = MedicalRecord(
            patientID: patientID,
            visitDate: visitDate,
            chiefComplaint: chiefComplaint.isEmpty ? nil : chiefComplaint,
            vitals: vitals,
            subjective: subjective.isEmpty ? nil : subjective,
            objective: objective.isEmpty ? nil : objective,
            assessment: assessment.isEmpty ? nil : assessment,
            plan: plan.isEmpty ? nil : plan
        )

        recordStore.addRecord(record)
        dismiss()
    }
}

struct DiagnosisEditorView: View {
    let patientID: UUID
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recordStore = MedicalRecordStore.shared

    @State private var icd10Code = ""
    @State private var description = ""
    @State private var type: DiagnosisType = .primary
    @State private var status: DiagnosisStatus = .active
    @State private var onsetDate: Date?
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Diagnostic") {
                    TextField("Code CIM-10", text: $icd10Code)
                        .accessibilityLabel("Code CIM-10")
                    TextField("Description *", text: $description)
                        .accessibilityLabel("Description du diagnostic, obligatoire")
                    Picker("Type", selection: $type) {
                        ForEach(DiagnosisType.allCases, id: \.self) { t in
                            Text(t.displayName).tag(t)
                        }
                    }
                    .accessibilityLabel("Type de diagnostic")
                    Picker("Statut", selection: $status) {
                        ForEach(DiagnosisStatus.allCases, id: \.self) { s in
                            Text(s.displayName).tag(s)
                        }
                    }
                    .accessibilityLabel("Statut du diagnostic")
                }

                Section("Dates") {
                    OptionalDatePicker(label: "Date de début", date: $onsetDate)
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 60)
                        .accessibilityLabel("Notes supplémentaires")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Nouveau diagnostic")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        saveDiagnosis()
                    }
                    .disabled(description.isEmpty)
                }
            }
        }
        .frame(minWidth: 450, minHeight: 400)
    }

    private func saveDiagnosis() {
        let diagnosis = Diagnosis(
            patientID: patientID,
            icd10Code: icd10Code.isEmpty ? nil : icd10Code,
            description: description,
            type: type,
            status: status,
            onsetDate: onsetDate,
            notes: notes.isEmpty ? nil : notes
        )
        recordStore.addDiagnosis(diagnosis)
        dismiss()
    }
}

struct PrescriptionEditorView: View {
    let patientID: UUID
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recordStore = MedicalRecordStore.shared

    @State private var medicationName = ""
    @State private var dosage = ""
    @State private var frequency: PrescriptionFrequency = .onceDaily
    @State private var route: MedicationRoute = .oral
    @State private var startDate = Date()
    @State private var endDate: Date?
    @State private var quantity = ""
    @State private var refills = "0"
    @State private var instructions = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Médicament") {
                    TextField("Nom du médicament *", text: $medicationName)
                        .accessibilityLabel("Nom du médicament, obligatoire")
                    TextField("Dosage *", text: $dosage)
                        .accessibilityLabel("Dosage, obligatoire")
                    Picker("Fréquence", selection: $frequency) {
                        ForEach(PrescriptionFrequency.allCases, id: \.self) { f in
                            Text(f.displayName).tag(f)
                        }
                    }
                    .accessibilityLabel("Fréquence de prise")
                    Picker("Voie", selection: $route) {
                        ForEach(MedicationRoute.allCases, id: \.self) { r in
                            Text(r.displayName).tag(r)
                        }
                    }
                    .accessibilityLabel("Voie d'administration")
                }

                Section("Durée") {
                    DatePicker("Date de début", selection: $startDate, displayedComponents: .date)
                        .accessibilityLabel("Date de début du traitement")
                    OptionalDatePicker(label: "Date de fin", date: $endDate)
                    HStack {
                        TextField("Quantité", text: $quantity)
                            .accessibilityLabel("Quantité prescrite")
                        TextField("Renouvellements", text: $refills)
                            .accessibilityLabel("Nombre de renouvellements")
                    }
                }

                Section("Instructions") {
                    TextEditor(text: $instructions)
                        .frame(minHeight: 60)
                        .accessibilityLabel("Instructions pour le patient")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Nouvelle prescription")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        savePrescription()
                    }
                    .disabled(medicationName.isEmpty || dosage.isEmpty)
                }
            }
        }
        .frame(minWidth: 450, minHeight: 500)
    }

    private func savePrescription() {
        let prescription = Prescription(
            patientID: patientID,
            medicationName: medicationName,
            dosage: dosage,
            frequency: frequency,
            route: route,
            startDate: startDate,
            endDate: endDate,
            quantity: Int(quantity),
            refills: Int(refills) ?? 0,
            instructions: instructions.isEmpty ? nil : instructions
        )
        recordStore.addPrescription(prescription)
        dismiss()
    }
}

struct InvoiceEditorView: View {
    let patientID: UUID
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Facture") {
                    Text("Fonctionnalité en cours de développement")
                        .foregroundColor(.secondary)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Nouvelle facture")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 300)
    }
}

struct AppointmentEditorView: View {
    enum Mode {
        case create
        case edit(Appointment)
    }

    let mode: Mode
    var patientID: UUID?
    @Environment(\.dismiss) private var dismiss
    @StateObject private var appointmentStore = AppointmentStore.shared
    @StateObject private var patientStore = PatientStore.shared

    @State private var selectedPatientID: UUID?
    @State private var startDate = Date()
    @State private var duration = 30
    @State private var type: AppointmentType = .consultation
    @State private var reason = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Patient") {
                    if let patientID = patientID {
                        if let patient = patientStore.patient(for: patientID) {
                            Text(patient.displayName)
                                .accessibilityLabel("Patient: \(patient.displayName)")
                        }
                    } else {
                        Picker("Patient", selection: $selectedPatientID) {
                            Text("Sélectionner...").tag(nil as UUID?)
                            ForEach(patientStore.patients) { patient in
                                Text(patient.displayName).tag(patient.id as UUID?)
                            }
                        }
                        .accessibilityLabel("Sélectionner un patient")
                    }
                }

                Section("Date et heure") {
                    DatePicker("Début", selection: $startDate)
                        .accessibilityLabel("Date et heure de début")
                    Picker("Durée", selection: $duration) {
                        Text("15 min").tag(15)
                        Text("30 min").tag(30)
                        Text("45 min").tag(45)
                        Text("1 heure").tag(60)
                        Text("1h30").tag(90)
                        Text("2 heures").tag(120)
                    }
                    .accessibilityLabel("Durée du rendez-vous")
                }

                Section("Détails") {
                    Picker("Type", selection: $type) {
                        ForEach(AppointmentType.allCases, id: \.self) { t in
                            Label(t.displayName, systemImage: t.icon).tag(t)
                        }
                    }
                    .accessibilityLabel("Type de rendez-vous")

                    TextField("Motif", text: $reason)
                        .accessibilityLabel("Motif du rendez-vous")
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 60)
                        .accessibilityLabel("Notes sur le rendez-vous")
                }
            }
            .formStyle(.grouped)
            .navigationTitle(mode.isCreate ? "Nouveau rendez-vous" : "Modifier rendez-vous")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        saveAppointment()
                    }
                    .disabled(effectivePatientID == nil)
                }
            }
            .onAppear {
                selectedPatientID = patientID
                loadAppointmentData()
            }
        }
        .frame(minWidth: 450, minHeight: 450)
    }

    private var effectivePatientID: UUID? {
        patientID ?? selectedPatientID
    }

    private func loadAppointmentData() {
        guard case .edit(let appointment) = mode else { return }
        selectedPatientID = appointment.patientID
        startDate = appointment.startTime
        duration = appointment.durationMinutes
        type = appointment.type
        reason = appointment.reason ?? ""
        notes = appointment.notes ?? ""
    }

    private func saveAppointment() {
        guard let pid = effectivePatientID else { return }

        let endDate = Calendar.current.date(byAdding: .minute, value: duration, to: startDate)!

        let appointment = Appointment(
            patientID: pid,
            startTime: startDate,
            endTime: endDate,
            type: type,
            reason: reason.isEmpty ? nil : reason,
            notes: notes.isEmpty ? nil : notes
        )

        appointmentStore.addAppointment(appointment)
        dismiss()
    }
}

extension AppointmentEditorView.Mode {
    var isCreate: Bool {
        if case .create = self { return true }
        return false
    }
}
