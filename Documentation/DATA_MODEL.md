# HumanCare Data Model

## Overview

SQLite database with SQLCipher encryption. Designed for full EHR-style patient management.

## Entity Relationship Diagram

```
┌─────────────┐     ┌─────────────────┐     ┌──────────────┐
│   Patient   │────<│   Appointment   │>────│   Provider   │
└─────────────┘     └─────────────────┘     └──────────────┘
       │
       │ 1:N
       ▼
┌─────────────────┐
│ MedicalRecord   │
└─────────────────┘
       │
       │ 1:N
       ▼
┌─────────────────┐     ┌─────────────────┐
│   Diagnosis     │     │   Treatment     │
└─────────────────┘     └─────────────────┘
       │                        │
       │                        │
       ▼                        ▼
┌─────────────────┐     ┌─────────────────┐
│  Prescription   │     │    Document     │
└─────────────────┘     └─────────────────┘
                               │
                               ▼
                        ┌─────────────────┐
                        │     Invoice     │
                        └─────────────────┘
```

## Tables

### Patient

Primary entity for patient information.

```sql
CREATE TABLE patient (
    id TEXT PRIMARY KEY,  -- UUID

    -- Identity
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    birth_date DATE,
    gender TEXT,  -- 'M', 'F', 'O', 'U'
    national_id TEXT,  -- Numéro de sécurité sociale

    -- Contact
    email TEXT,
    phone_primary TEXT,
    phone_secondary TEXT,

    -- Address
    address_line1 TEXT,
    address_line2 TEXT,
    city TEXT,
    postal_code TEXT,
    country TEXT DEFAULT 'FR',

    -- Medical
    blood_type TEXT,  -- 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
    allergies TEXT,  -- JSON array
    chronic_conditions TEXT,  -- JSON array
    emergency_contact_name TEXT,
    emergency_contact_phone TEXT,

    -- Insurance
    insurance_provider TEXT,
    insurance_number TEXT,
    insurance_expiry DATE,

    -- Metadata
    notes TEXT,
    is_active INTEGER DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    -- Search optimization
    search_text TEXT GENERATED ALWAYS AS (
        lower(first_name || ' ' || last_name || ' ' || coalesce(email, '') || ' ' || coalesce(phone_primary, ''))
    ) STORED
);

CREATE INDEX idx_patient_name ON patient(last_name, first_name);
CREATE INDEX idx_patient_search ON patient(search_text);
CREATE INDEX idx_patient_active ON patient(is_active);
```

### Appointment

Patient appointments and scheduling.

```sql
CREATE TABLE appointment (
    id TEXT PRIMARY KEY,
    patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,

    -- Scheduling
    start_time DATETIME NOT NULL,
    end_time DATETIME NOT NULL,
    duration_minutes INTEGER GENERATED ALWAYS AS (
        (julianday(end_time) - julianday(start_time)) * 1440
    ) STORED,

    -- Details
    type TEXT NOT NULL,  -- 'consultation', 'follow_up', 'emergency', 'procedure', 'other'
    status TEXT DEFAULT 'scheduled',  -- 'scheduled', 'confirmed', 'arrived', 'in_progress', 'completed', 'cancelled', 'no_show'
    reason TEXT,
    notes TEXT,

    -- Reminders
    reminder_sent INTEGER DEFAULT 0,
    reminder_time DATETIME,

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_appointment_patient ON appointment(patient_id);
CREATE INDEX idx_appointment_time ON appointment(start_time);
CREATE INDEX idx_appointment_status ON appointment(status);
```

### MedicalRecord

Clinical encounters and visits.

```sql
CREATE TABLE medical_record (
    id TEXT PRIMARY KEY,
    patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
    appointment_id TEXT REFERENCES appointment(id),

    -- Visit info
    visit_date DATETIME NOT NULL,
    chief_complaint TEXT,

    -- Vitals
    weight_kg REAL,
    height_cm REAL,
    blood_pressure_systolic INTEGER,
    blood_pressure_diastolic INTEGER,
    heart_rate INTEGER,
    temperature_celsius REAL,
    respiratory_rate INTEGER,
    oxygen_saturation INTEGER,

    -- Clinical notes
    subjective TEXT,  -- Patient's description
    objective TEXT,   -- Clinical findings
    assessment TEXT,  -- Diagnosis/impression
    plan TEXT,        -- Treatment plan

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_medical_record_patient ON medical_record(patient_id);
CREATE INDEX idx_medical_record_date ON medical_record(visit_date);
```

### Diagnosis

ICD-10 coded diagnoses.

```sql
CREATE TABLE diagnosis (
    id TEXT PRIMARY KEY,
    patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
    medical_record_id TEXT REFERENCES medical_record(id),

    -- Diagnosis
    icd10_code TEXT,
    description TEXT NOT NULL,
    type TEXT DEFAULT 'primary',  -- 'primary', 'secondary', 'differential'
    status TEXT DEFAULT 'active',  -- 'active', 'resolved', 'chronic', 'ruled_out'

    -- Timeline
    onset_date DATE,
    resolved_date DATE,

    -- Notes
    notes TEXT,

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_diagnosis_patient ON diagnosis(patient_id);
CREATE INDEX idx_diagnosis_status ON diagnosis(status);
```

### Treatment

Procedures and treatments performed.

```sql
CREATE TABLE treatment (
    id TEXT PRIMARY KEY,
    patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
    medical_record_id TEXT REFERENCES medical_record(id),
    diagnosis_id TEXT REFERENCES diagnosis(id),

    -- Treatment
    code TEXT,  -- CPT/CCAM code
    name TEXT NOT NULL,
    description TEXT,

    -- Timeline
    performed_date DATETIME,
    status TEXT DEFAULT 'planned',  -- 'planned', 'in_progress', 'completed', 'cancelled'

    -- Outcome
    outcome TEXT,
    complications TEXT,

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_treatment_patient ON treatment(patient_id);
CREATE INDEX idx_treatment_date ON treatment(performed_date);
```

### Prescription

Medications prescribed.

```sql
CREATE TABLE prescription (
    id TEXT PRIMARY KEY,
    patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
    medical_record_id TEXT REFERENCES medical_record(id),
    diagnosis_id TEXT REFERENCES diagnosis(id),

    -- Medication
    medication_name TEXT NOT NULL,
    dosage TEXT NOT NULL,
    frequency TEXT NOT NULL,  -- 'once_daily', 'twice_daily', 'three_times_daily', 'as_needed', 'custom'
    frequency_custom TEXT,
    route TEXT DEFAULT 'oral',  -- 'oral', 'topical', 'injection', 'inhalation', 'other'

    -- Duration
    start_date DATE NOT NULL,
    end_date DATE,
    quantity INTEGER,
    refills INTEGER DEFAULT 0,

    -- Status
    status TEXT DEFAULT 'active',  -- 'active', 'completed', 'discontinued', 'on_hold'
    discontinue_reason TEXT,

    -- Instructions
    instructions TEXT,

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_prescription_patient ON prescription(patient_id);
CREATE INDEX idx_prescription_status ON prescription(status);
CREATE INDEX idx_prescription_dates ON prescription(start_date, end_date);
```

### Document

Attached files and scans.

```sql
CREATE TABLE document (
    id TEXT PRIMARY KEY,
    patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
    medical_record_id TEXT REFERENCES medical_record(id),

    -- File info
    filename TEXT NOT NULL,
    file_type TEXT NOT NULL,  -- 'pdf', 'image', 'lab_result', 'scan', 'other'
    mime_type TEXT NOT NULL,
    file_size INTEGER NOT NULL,

    -- Storage
    storage_path TEXT NOT NULL,  -- Relative path in app container
    checksum TEXT NOT NULL,  -- SHA-256

    -- Description
    title TEXT,
    description TEXT,
    document_date DATE,

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_document_patient ON document(patient_id);
CREATE INDEX idx_document_type ON document(file_type);
```

### Invoice

Billing and payments.

```sql
CREATE TABLE invoice (
    id TEXT PRIMARY KEY,
    patient_id TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
    appointment_id TEXT REFERENCES appointment(id),

    -- Invoice details
    invoice_number TEXT UNIQUE NOT NULL,
    invoice_date DATE NOT NULL,
    due_date DATE,

    -- Amounts (in cents to avoid floating point)
    subtotal_cents INTEGER NOT NULL DEFAULT 0,
    tax_cents INTEGER NOT NULL DEFAULT 0,
    discount_cents INTEGER NOT NULL DEFAULT 0,
    total_cents INTEGER GENERATED ALWAYS AS (subtotal_cents + tax_cents - discount_cents) STORED,

    -- Payment
    status TEXT DEFAULT 'draft',  -- 'draft', 'sent', 'paid', 'partial', 'overdue', 'cancelled'
    paid_amount_cents INTEGER DEFAULT 0,
    payment_date DATE,
    payment_method TEXT,  -- 'cash', 'card', 'check', 'transfer', 'insurance'

    -- Insurance
    insurance_claim_id TEXT,
    insurance_status TEXT,  -- 'not_submitted', 'submitted', 'approved', 'denied', 'partial'

    -- Notes
    notes TEXT,

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_invoice_patient ON invoice(patient_id);
CREATE INDEX idx_invoice_status ON invoice(status);
CREATE INDEX idx_invoice_date ON invoice(invoice_date);
```

### InvoiceItem

Line items for invoices.

```sql
CREATE TABLE invoice_item (
    id TEXT PRIMARY KEY,
    invoice_id TEXT NOT NULL REFERENCES invoice(id) ON DELETE CASCADE,

    -- Item details
    description TEXT NOT NULL,
    code TEXT,  -- CPT/CCAM code
    quantity INTEGER DEFAULT 1,
    unit_price_cents INTEGER NOT NULL,
    total_cents INTEGER GENERATED ALWAYS AS (quantity * unit_price_cents) STORED,

    -- References
    treatment_id TEXT REFERENCES treatment(id),

    -- Metadata
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_invoice_item_invoice ON invoice_item(invoice_id);
```

### AuditLog

Security audit trail.

```sql
CREATE TABLE audit_log (
    id TEXT PRIMARY KEY,

    -- What
    table_name TEXT NOT NULL,
    record_id TEXT NOT NULL,
    action TEXT NOT NULL,  -- 'create', 'read', 'update', 'delete', 'export'

    -- Changes
    old_values TEXT,  -- JSON
    new_values TEXT,  -- JSON

    -- When/Who
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,

    -- Device info
    device_id TEXT,
    app_version TEXT
);

CREATE INDEX idx_audit_log_table ON audit_log(table_name, record_id);
CREATE INDEX idx_audit_log_time ON audit_log(timestamp);
```

### UserPreferences

App settings and preferences.

```sql
CREATE TABLE user_preferences (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL,  -- JSON encoded
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### KeyboardShortcut

Custom keyboard shortcut bindings.

```sql
CREATE TABLE keyboard_shortcut (
    id TEXT PRIMARY KEY,

    -- Shortcut
    action_id TEXT NOT NULL UNIQUE,  -- e.g., 'patient.new', 'search.global'
    key_combination TEXT NOT NULL,  -- e.g., '⌘N', '⌘⇧F'

    -- Metadata
    is_custom INTEGER DEFAULT 0,  -- 0 = default, 1 = user modified
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_shortcut_action ON keyboard_shortcut(action_id);
```

## CloudKit Sync Strategy

### Synced Tables
- patient
- appointment
- medical_record
- diagnosis
- treatment
- prescription
- invoice
- invoice_item
- user_preferences
- keyboard_shortcut

### Local Only
- document (file paths are local; files sync via iCloud Drive)
- audit_log (device-specific)

### Sync Fields

Each synced table includes:
```sql
-- Added to all synced tables
sync_id TEXT,  -- CloudKit record ID
sync_status TEXT DEFAULT 'pending',  -- 'pending', 'synced', 'conflict'
sync_timestamp DATETIME,
is_deleted INTEGER DEFAULT 0  -- Soft delete for sync
```

## Migration Strategy

### From CSV
1. Map CSV columns to patient fields
2. Generate UUIDs for all records
3. Validate data types
4. Import in transaction

### From JSON
1. Parse JSON structure
2. Map to appropriate tables
3. Maintain relationships via IDs

### Backup Format (.hcbackup)
- SQLite database export
- Encrypted with user's key
- Includes schema version
- Includes all documents as attachments
