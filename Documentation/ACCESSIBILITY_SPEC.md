# HumanCare Accessibility Specification

## Design Philosophy

HumanCare is built **accessibility-first**, not accessibility-retrofitted. Every feature is designed from the start to work fully with VoiceOver, keyboard navigation, and low-vision accommodations.

## VoiceOver Support

### Principles

1. **Every element is labeled** - No unlabeled buttons, images, or controls
2. **Logical reading order** - Content flows naturally when navigating
3. **Meaningful hints** - Context-sensitive help for complex actions
4. **Rotor support** - Quick navigation by headings, links, and custom categories
5. **Live regions** - Dynamic content changes announced appropriately

### Implementation Guidelines

#### Labels (accessibilityLabel)

Every interactive element MUST have a clear, concise label:

```swift
// ✅ Good
Button(action: addPatient) {
    Image(systemName: "plus")
}
.accessibilityLabel("Ajouter un patient")

// ❌ Bad - relies on icon alone
Button(action: addPatient) {
    Image(systemName: "plus")
}
```

#### Hints (accessibilityHint)

Provide additional context for non-obvious actions:

```swift
Button(action: exportData) {
    Text("Exporter")
}
.accessibilityLabel("Exporter les données")
.accessibilityHint("Crée un fichier de sauvegarde chiffré")
```

#### Values (accessibilityValue)

For elements with state:

```swift
Toggle(isOn: $isActive) {
    Text("Patient actif")
}
.accessibilityValue(isActive ? "Activé" : "Désactivé")
```

#### Grouping

Group related elements to reduce navigation complexity:

```swift
HStack {
    Text(patient.firstName)
    Text(patient.lastName)
}
.accessibilityElement(children: .combine)
.accessibilityLabel("\(patient.firstName) \(patient.lastName)")
```

### Custom Rotor Actions

Define custom rotor categories for quick navigation:

```swift
.accessibilityRotor("Patients") {
    ForEach(patients) { patient in
        AccessibilityRotorEntry(patient.fullName, id: patient.id)
    }
}

.accessibilityRotor("Rendez-vous") {
    ForEach(appointments) { apt in
        AccessibilityRotorEntry(apt.summary, id: apt.id)
    }
}
```

### Live Regions

Announce dynamic changes:

```swift
// For search results
Text("\(resultCount) résultats")
    .accessibilityLiveRegion(.polite)

// For urgent alerts
Text("Conflit de rendez-vous détecté")
    .accessibilityLiveRegion(.assertive)
```

### Focus Management

Control focus programmatically for better flow:

```swift
@AccessibilityFocusState private var focusedField: Field?

enum Field: Hashable {
    case firstName, lastName, email
}

TextField("Prénom", text: $firstName)
    .accessibilityFocused($focusedField, equals: .firstName)

// Move focus after action
Button("Suivant") {
    focusedField = .lastName
}
```

## Keyboard Navigation

### Global Shortcuts (Default)

| Action | Shortcut | Category |
|--------|----------|----------|
| Nouveau patient | ⌘N | Patient |
| Recherche globale | ⌘F | Navigation |
| Palette de commandes | ⌘K | Navigation |
| Fermer vue | ⌘W | Navigation |
| Préférences | ⌘, | App |
| Patient suivant | ⌘↓ | Patient |
| Patient précédent | ⌘↑ | Patient |
| Onglet suivant | ⌃Tab | Navigation |
| Onglet précédent | ⌃⇧Tab | Navigation |
| Nouveau rendez-vous | ⌘⇧N | Rendez-vous |
| Aujourd'hui | ⌘T | Calendrier |
| Sauvegarder | ⌘S | Édition |
| Annuler | ⌘Z | Édition |
| Rétablir | ⌘⇧Z | Édition |
| Aide | ⌘? | App |
| Zoom avant | ⌘+ | Affichage |
| Zoom arrière | ⌘- | Affichage |
| Taille par défaut | ⌘0 | Affichage |

### Navigation Shortcuts

| Action | Shortcut |
|--------|----------|
| Aller aux patients | ⌘1 |
| Aller au calendrier | ⌘2 |
| Aller à la recherche | ⌘3 |
| Aller aux préférences | ⌘4 |
| Barre latérale | ⌘\ |
| Inspecteur | ⌘⌥I |

### Shortcut Customization

Users can rebind ANY shortcut:

```swift
struct ShortcutBinding: Identifiable, Codable {
    let id: String  // Action identifier
    var keyEquivalent: KeyEquivalent
    var modifiers: EventModifiers
    var isCustom: Bool

    static let defaults: [ShortcutBinding] = [
        ShortcutBinding(id: "patient.new", keyEquivalent: "n", modifiers: .command, isCustom: false),
        // ...
    ]
}
```

### Shortcut Conflict Detection

When user sets a shortcut:
1. Check for conflicts with existing shortcuts
2. Check for conflicts with system shortcuts
3. Warn and offer to reassign

### Shortcut Profiles

Save/load shortcut configurations:
- Default (reset)
- Custom 1, Custom 2, etc.
- Import/Export as JSON

## Low-Vision Support

### Theme System

#### Built-in Themes

1. **Light** (default)
   - Background: #FFFFFF
   - Text: #1A1A1A
   - Accent: #007AFF
   - Secondary: #8E8E93

2. **Dark**
   - Background: #1C1C1E
   - Text: #FFFFFF
   - Accent: #0A84FF
   - Secondary: #8E8E93

3. **High Contrast Light**
   - Background: #FFFFFF
   - Text: #000000
   - Accent: #0000FF
   - Borders: 2px solid #000000

4. **High Contrast Dark**
   - Background: #000000
   - Text: #FFFFFF
   - Accent: #00FFFF
   - Borders: 2px solid #FFFFFF

5. **Sepia** (reduced eye strain)
   - Background: #FBF0D9
   - Text: #5B4636
   - Accent: #8B4513

#### Custom Themes

Users can create custom themes with:
- Background color
- Primary text color
- Secondary text color
- Accent color
- Border color
- Border width (0-4px)

### Typography

#### Font Size Scale

Independent of system Dynamic Type:

| Level | Default | Min | Max |
|-------|---------|-----|-----|
| Body | 14pt | 12pt | 28pt |
| Headline | 17pt | 14pt | 34pt |
| Title | 22pt | 18pt | 44pt |
| Caption | 12pt | 10pt | 24pt |

#### Font Weight Options

- Regular
- Medium
- Semibold
- Bold (default for headings)

#### Font Family

- System (SF Pro) - default
- Monospace (SF Mono)
- OpenDyslexic (for dyslexia support)

### Focus Indicators

All focusable elements have:
- Visible focus ring (configurable color)
- Minimum 3px ring width
- High contrast against background

```swift
.focusable()
.focused($isFocused)
.overlay(
    RoundedRectangle(cornerRadius: 8)
        .stroke(isFocused ? theme.focusColor : .clear, lineWidth: 3)
)
```

### Color Independence

**NEVER** use color as the sole indicator:

```swift
// ✅ Good - icon + color + text
HStack {
    Image(systemName: "exclamationmark.triangle.fill")
    Text("Attention")
}
.foregroundColor(.yellow)

// ❌ Bad - color only
Circle()
    .fill(.red)  // What does red mean?
```

### Reduced Motion

Respect system preference:

```swift
@Environment(\.accessibilityReduceMotion) var reduceMotion

withAnimation(reduceMotion ? nil : .spring()) {
    // Animation
}
```

### Minimum Touch Targets

All interactive elements: minimum 44x44 points

```swift
Button(action: {}) {
    Image(systemName: "xmark")
        .frame(minWidth: 44, minHeight: 44)
}
```

## Testing Requirements

### Automated Tests

1. **Accessibility Audit** - Run Xcode accessibility inspector on all views
2. **Label Coverage** - 100% of interactive elements must have labels
3. **Contrast Ratios** - WCAG AA minimum (4.5:1 for text, 3:1 for large text)

### Manual Testing Checklist

- [ ] Complete app flow using VoiceOver only
- [ ] Complete app flow using keyboard only
- [ ] Test all themes at maximum font size
- [ ] Test all themes with system high contrast
- [ ] Test with reduced motion enabled
- [ ] Test on external display (different DPI)

### User Testing

Before release:
- Test with actual VoiceOver users
- Test with low-vision users
- Gather feedback and iterate

## Localization for Accessibility

All accessibility labels support:
- French (primary)
- English

```swift
// Localizable.strings (French)
"accessibility.patient.add" = "Ajouter un patient";

// Localizable.strings (English)
"accessibility.patient.add" = "Add patient";

// Usage
.accessibilityLabel(String(localized: "accessibility.patient.add"))
```

## WCAG 2.1 Compliance

Target: **WCAG 2.1 Level AA**

### Perceivable
- [x] Text alternatives for images
- [x] Captions (N/A - no video)
- [x] Adaptable content
- [x] Distinguishable (contrast, resize text)

### Operable
- [x] Keyboard accessible
- [x] Enough time (no timeouts)
- [x] Seizure-safe (no flashing)
- [x] Navigable

### Understandable
- [x] Readable text
- [x] Predictable behavior
- [x] Input assistance (error prevention)

### Robust
- [x] Compatible with assistive technology
- [x] Status messages announced
