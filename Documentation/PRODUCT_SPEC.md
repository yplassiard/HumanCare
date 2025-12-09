# HumanCare - Product Specification

## Overview

HumanCare is a fully accessible patient database management application for medical professionals. Built with SwiftUI for macOS, designed from the ground up for VoiceOver users and low-vision accessibility.

## Target Platform

- **Primary**: macOS (App Store)
- **Future**: iOS/iPadOS (Universal app)
- **Tech Stack**: SwiftUI, SQLite (SQLCipher for encryption), CloudKit/iCloud

## Core Features

### 1. Patient Management (Full EHR-style)

- **Contact Information**: Name, phone, email, address
- **Medical Records**: Diagnoses, conditions, allergies
- **Appointments**: Scheduling, history, reminders
- **Treatments**: Procedures, medications, dosages
- **Medical History**: Chronological health timeline
- **Prescriptions**: Current and historical medications
- **Documents**: Attached files (PDFs, images, scans)
- **Billing**: Invoices, payments, insurance info

### 2. Encryption & Security

- **At-rest encryption**: SQLCipher (AES-256)
- **Keychain integration**: Secure key storage
- **Biometric unlock**: Touch ID / password fallback
- **Auto-lock**: Configurable timeout
- **Audit logging**: Track all data access

### 3. Backup & Sync

- **iCloud Sync**: Encrypted CloudKit containers
- **Manual Export**: Encrypted backup files (.hcbackup)
- **Import**: Migration from CSV, JSON, or backup files
- **Versioning**: Point-in-time recovery

### 4. Accessibility (100% VoiceOver Compatible)

- **Full VoiceOver support**: All UI elements labeled
- **Rotor actions**: Quick navigation by patient, field, action
- **Accessibility hints**: Contextual help for all controls
- **High contrast themes**: Multiple color schemes
- **Dynamic Type**: Scalable text throughout
- **Reduce Motion**: Respects system preferences
- **Focus management**: Logical tab order

### 5. Keyboard-First Design

- **Global shortcuts**: Customizable hotkeys for all actions
- **Command palette**: ⌘K for quick actions
- **Navigation**: Arrow keys, Tab, Enter workflow
- **Search**: ⌘F instant patient search
- **User-defined shortcuts**: Full remapping support
- **Shortcut profiles**: Save/load shortcut configurations

### 6. Low-Vision Support

- **Theme system**:
  - Light (default)
  - Dark
  - High Contrast Light
  - High Contrast Dark
  - Custom (user-defined colors)
- **Adjustable font sizes**: Independent of system
- **Color coding**: Optional, never sole indicator
- **Focus indicators**: Bold, visible focus rings

## Data Model

See `DATA_MODEL.md` for complete schema.

## User Interface

### Main Views

1. **Patient List**: Searchable, sortable table
2. **Patient Detail**: Tabbed interface (Info, Medical, Appointments, Documents, Billing)
3. **Calendar**: Appointment overview
4. **Search**: Global search with filters
5. **Settings**: Preferences, shortcuts, themes, backup

### Navigation

- Sidebar: Main sections
- Content: Selected view
- Inspector: Quick details (optional)

## App Store Requirements

- **Privacy**: No analytics, no tracking
- **Data**: Stored locally + iCloud (user's account)
- **Sandboxed**: Full App Store compliance
- **Notarized**: Code signed and notarized
- **RGPD/GDPR**: User controls all data

## Localization

- French (primary)
- English
- Accessibility labels in both languages

## Version Roadmap

### v1.0 (MVP)
- Patient CRUD operations
- Basic medical records
- Appointments
- Full accessibility
- Keyboard shortcuts
- iCloud backup
- 3 themes

### v1.1
- Document attachments
- Billing module
- Custom themes
- Shortcut profiles

### v1.2
- iOS companion app
- Advanced search
- Reporting

## Technical Requirements

- macOS 14.0+ (Sonoma)
- Xcode 15+
- Swift 5.9+
- SwiftUI + SwiftData (or GRDB for SQLite)
