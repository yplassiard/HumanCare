import SwiftUI

/// Full patient editor with all fields organized in sections
struct PatientEditorView: View {
    enum Mode {
        case create
        case edit(Patient)

        var title: String {
            switch self {
            case .create: return "Nouveau patient"
            case .edit: return "Modifier le patient"
            }
        }
    }

    let mode: Mode
    let onSave: ((Patient) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @StateObject private var patientStore = PatientStore.shared

    // MARK: - Form State

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var birthDate: Date?
    @State private var showBirthDatePicker = false
    @State private var gender: Gender?
    @State private var nationalID = ""

    @State private var email = ""
    @State private var phonePrimary = ""
    @State private var phoneSecondary = ""

    @State private var addressLine1 = ""
    @State private var addressLine2 = ""
    @State private var city = ""
    @State private var postalCode = ""
    @State private var country = "France"

    @State private var bloodType: BloodType?
    @State private var allergiesText = ""
    @State private var chronicConditionsText = ""
    @State private var emergencyContactName = ""
    @State private var emergencyContactPhone = ""

    @State private var insuranceProvider = ""
    @State private var insuranceNumber = ""
    @State private var insuranceExpiry: Date?
    @State private var showInsuranceExpiryPicker = false

    @State private var notes = ""
    @State private var isActive = true

    // Validation
    @State private var showValidationError = false
    @State private var validationMessage = ""

    init(mode: Mode, onSave: ((Patient) -> Void)? = nil) {
        self.mode = mode
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                identitySection
                contactSection
                addressSection
                medicalSection
                emergencySection
                insuranceSection
                notesSection
                statusSection
            }
            .formStyle(.grouped)
            .navigationTitle(mode.title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        dismiss()
                    }
                    .accessibilityLabel("Annuler et fermer")
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        savePatient()
                    }
                    .disabled(firstName.isEmpty || lastName.isEmpty)
                    .accessibilityLabel("Enregistrer le patient")
                }
            }
            .alert("Erreur de validation", isPresented: $showValidationError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(validationMessage)
            }
            .onAppear {
                loadPatientData()
            }
        }
        .frame(minWidth: 500, minHeight: 600)
    }

    // MARK: - Sections

    private var identitySection: some View {
        Section {
            TextField("Prénom *", text: $firstName)
                .accessibilityLabel("Prénom du patient, obligatoire")

            TextField("Nom *", text: $lastName)
                .accessibilityLabel("Nom du patient, obligatoire")

            OptionalDatePicker(
                label: "Date de naissance",
                date: $birthDate,
                displayedComponents: .date
            )
            .accessibilityLabel("Date de naissance")

            Picker("Genre", selection: $gender) {
                Text("Non précisé").tag(nil as Gender?)
                ForEach(Gender.allCases, id: \.self) { g in
                    Text(g.displayName).tag(g as Gender?)
                }
            }
            .accessibilityLabel("Genre du patient")

            TextField("N° Sécurité sociale", text: $nationalID)
                .accessibilityLabel("Numéro de sécurité sociale")
        } header: {
            Text("Identité")
        } footer: {
            Text("* Champs obligatoires")
        }
    }

    private var contactSection: some View {
        Section("Contact") {
            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .accessibilityLabel("Adresse email")

            TextField("Téléphone principal", text: $phonePrimary)
                .textContentType(.telephoneNumber)
                .accessibilityLabel("Numéro de téléphone principal")

            TextField("Téléphone secondaire", text: $phoneSecondary)
                .textContentType(.telephoneNumber)
                .accessibilityLabel("Numéro de téléphone secondaire")
        }
    }

    private var addressSection: some View {
        Section("Adresse") {
            TextField("Adresse ligne 1", text: $addressLine1)
                .textContentType(.streetAddressLine1)
                .accessibilityLabel("Adresse, première ligne")

            TextField("Adresse ligne 2", text: $addressLine2)
                .textContentType(.streetAddressLine2)
                .accessibilityLabel("Adresse, deuxième ligne")

            HStack {
                TextField("Code postal", text: $postalCode)
                    .textContentType(.postalCode)
                    .frame(width: 100)
                    .accessibilityLabel("Code postal")

                TextField("Ville", text: $city)
                    .textContentType(.addressCity)
                    .accessibilityLabel("Ville")
            }

            TextField("Pays", text: $country)
                .textContentType(.countryName)
                .accessibilityLabel("Pays")
        }
    }

    private var medicalSection: some View {
        Section {
            Picker("Groupe sanguin", selection: $bloodType) {
                Text("Non renseigné").tag(nil as BloodType?)
                ForEach(BloodType.allCases, id: \.self) { bt in
                    Text(bt.displayName).tag(bt as BloodType?)
                }
            }
            .accessibilityLabel("Groupe sanguin")

            VStack(alignment: .leading) {
                Text("Allergies")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Séparer par des virgules", text: $allergiesText, axis: .vertical)
                    .lineLimit(2...4)
                    .accessibilityLabel("Liste des allergies, séparer par des virgules")
            }

            VStack(alignment: .leading) {
                Text("Conditions chroniques")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Séparer par des virgules", text: $chronicConditionsText, axis: .vertical)
                    .lineLimit(2...4)
                    .accessibilityLabel("Conditions chroniques, séparer par des virgules")
            }
        } header: {
            Text("Informations médicales")
        }
    }

    private var emergencySection: some View {
        Section("Contact d'urgence") {
            TextField("Nom du contact", text: $emergencyContactName)
                .accessibilityLabel("Nom du contact d'urgence")

            TextField("Téléphone du contact", text: $emergencyContactPhone)
                .textContentType(.telephoneNumber)
                .accessibilityLabel("Téléphone du contact d'urgence")
        }
    }

    private var insuranceSection: some View {
        Section("Assurance") {
            TextField("Organisme", text: $insuranceProvider)
                .accessibilityLabel("Organisme d'assurance")

            TextField("Numéro d'adhérent", text: $insuranceNumber)
                .accessibilityLabel("Numéro d'adhérent")

            OptionalDatePicker(
                label: "Date d'expiration",
                date: $insuranceExpiry,
                displayedComponents: .date
            )
            .accessibilityLabel("Date d'expiration de l'assurance")
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextEditor(text: $notes)
                .frame(minHeight: 80)
                .accessibilityLabel("Notes sur le patient")
        }
    }

    private var statusSection: some View {
        Section {
            Toggle("Patient actif", isOn: $isActive)
                .accessibilityLabel("Patient actif")
                .accessibilityHint("Désactivez pour archiver ce patient")
        }
    }

    // MARK: - Actions

    private func loadPatientData() {
        guard case .edit(let patient) = mode else { return }

        firstName = patient.firstName
        lastName = patient.lastName
        birthDate = patient.birthDate
        gender = patient.gender
        nationalID = patient.nationalID ?? ""
        email = patient.email ?? ""
        phonePrimary = patient.phonePrimary ?? ""
        phoneSecondary = patient.phoneSecondary ?? ""
        addressLine1 = patient.addressLine1 ?? ""
        addressLine2 = patient.addressLine2 ?? ""
        city = patient.city ?? ""
        postalCode = patient.postalCode ?? ""
        country = patient.country
        bloodType = patient.bloodType
        allergiesText = patient.allergies.joined(separator: ", ")
        chronicConditionsText = patient.chronicConditions.joined(separator: ", ")
        emergencyContactName = patient.emergencyContactName ?? ""
        emergencyContactPhone = patient.emergencyContactPhone ?? ""
        insuranceProvider = patient.insuranceProvider ?? ""
        insuranceNumber = patient.insuranceNumber ?? ""
        insuranceExpiry = patient.insuranceExpiry
        notes = patient.notes ?? ""
        isActive = patient.isActive
    }

    private func savePatient() {
        guard !firstName.trimmingCharacters(in: .whitespaces).isEmpty,
              !lastName.trimmingCharacters(in: .whitespaces).isEmpty else {
            validationMessage = "Le prénom et le nom sont obligatoires."
            showValidationError = true
            return
        }

        let allergies = allergiesText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let chronicConditions = chronicConditionsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var patient: Patient

        switch mode {
        case .create:
            patient = Patient(
                firstName: firstName.trimmingCharacters(in: .whitespaces),
                lastName: lastName.trimmingCharacters(in: .whitespaces)
            )
        case .edit(let existing):
            patient = existing
            patient.firstName = firstName.trimmingCharacters(in: .whitespaces)
            patient.lastName = lastName.trimmingCharacters(in: .whitespaces)
        }

        patient.birthDate = birthDate
        patient.gender = gender
        patient.nationalID = nationalID.isEmpty ? nil : nationalID
        patient.email = email.isEmpty ? nil : email
        patient.phonePrimary = phonePrimary.isEmpty ? nil : phonePrimary
        patient.phoneSecondary = phoneSecondary.isEmpty ? nil : phoneSecondary
        patient.addressLine1 = addressLine1.isEmpty ? nil : addressLine1
        patient.addressLine2 = addressLine2.isEmpty ? nil : addressLine2
        patient.city = city.isEmpty ? nil : city
        patient.postalCode = postalCode.isEmpty ? nil : postalCode
        patient.country = country
        patient.bloodType = bloodType
        patient.allergies = allergies
        patient.chronicConditions = chronicConditions
        patient.emergencyContactName = emergencyContactName.isEmpty ? nil : emergencyContactName
        patient.emergencyContactPhone = emergencyContactPhone.isEmpty ? nil : emergencyContactPhone
        patient.insuranceProvider = insuranceProvider.isEmpty ? nil : insuranceProvider
        patient.insuranceNumber = insuranceNumber.isEmpty ? nil : insuranceNumber
        patient.insuranceExpiry = insuranceExpiry
        patient.notes = notes.isEmpty ? nil : notes
        patient.isActive = isActive

        switch mode {
        case .create:
            patientStore.addPatient(patient)
        case .edit:
            patientStore.updatePatient(patient)
        }

        onSave?(patient)
        dismiss()
    }
}

// MARK: - Optional Date Picker

struct OptionalDatePicker: View {
    let label: String
    @Binding var date: Date?
    var displayedComponents: DatePickerComponents = .date

    @State private var showPicker = false
    @State private var tempDate = Date()

    var body: some View {
        HStack {
            Text(label)

            Spacer()

            if let date = date {
                Text(date, style: .date)
                    .foregroundColor(.primary)

                Button {
                    self.date = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Effacer la date")
            } else {
                Button("Définir") {
                    tempDate = Date()
                    showPicker = true
                }
                .foregroundColor(.accentColor)
            }
        }
        .sheet(isPresented: $showPicker) {
            NavigationStack {
                DatePicker(
                    label,
                    selection: $tempDate,
                    displayedComponents: displayedComponents
                )
                .datePickerStyle(.graphical)
                .padding()
                .navigationTitle(label)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Annuler") {
                            showPicker = false
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK") {
                            date = tempDate
                            showPicker = false
                        }
                    }
                }
            }
            .frame(minWidth: 350, minHeight: 400)
        }
    }
}

#Preview {
    PatientEditorView(mode: .create)
}
