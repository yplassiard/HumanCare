# HumanCare

Application de gestion de patientèle accessible pour macOS.

## Fonctionnalités

### Gestion des patients (EHR complet)
- Informations de contact
- Dossiers médicaux
- Rendez-vous
- Traitements et prescriptions
- Documents
- Facturation

### Accessibilité (100% VoiceOver)
- Support VoiceOver complet
- Navigation au clavier uniquement possible
- Thèmes haute visibilité pour malvoyants
- Tailles de police ajustables
- Indicateurs de focus visibles

### Raccourcis clavier
- Tous les raccourcis personnalisables
- Profils de raccourcis sauvegardables
- Palette de commandes (⌘K)

### Sécurité
- Chiffrement AES-256-GCM
- Stockage des clés dans le Trousseau
- Journal d'audit RGPD
- Authentification Touch ID

### Sauvegarde
- Synchronisation iCloud chiffrée
- Export/import de sauvegardes
- Sauvegardes automatiques

## Configuration requise

- macOS 14.0 (Sonoma) ou supérieur
- Xcode 15+
- Swift 5.9+

## Installation

1. Cloner le repository
2. Ouvrir `HumanCare.xcodeproj` dans Xcode
3. Configurer les identifiants de bundle et l'équipe de développement
4. Build et run

## Structure du projet

```
HumanCare/
├── App/                    # Point d'entrée et état global
├── Models/                 # Modèles de données
├── Views/                  # Vues SwiftUI
│   ├── Patients/
│   ├── Appointments/
│   ├── Calendar/
│   ├── Search/
│   ├── Settings/
│   └── Components/
├── ViewModels/            # View models
├── Services/              # Services métier
│   ├── Database/          # SQLite
│   ├── Encryption/        # Chiffrement
│   ├── Sync/              # iCloud
│   └── Accessibility/     # Thèmes, raccourcis
├── Utilities/             # Utilitaires
├── Resources/             # Assets, localisations
└── Extensions/            # Extensions Swift
```

## Documentation

- [Spécification produit](Documentation/PRODUCT_SPEC.md)
- [Modèle de données](Documentation/DATA_MODEL.md)
- [Spécification accessibilité](Documentation/ACCESSIBILITY_SPEC.md)
- [Analyse concurrentielle](Documentation/COMPETITIVE_ANALYSIS.md)

## Raccourcis par défaut

| Action | Raccourci |
|--------|-----------|
| Nouveau patient | ⌘N |
| Nouveau rendez-vous | ⌘⇧N |
| Recherche globale | ⌘F |
| Palette de commandes | ⌘K |
| Patients | ⌘1 |
| Calendrier | ⌘2 |
| Recherche | ⌘3 |
| Préférences | ⌘4 |

## Licence

Propriétaire - Tous droits réservés

## Contact

Pour toute question ou suggestion, veuillez ouvrir une issue.
