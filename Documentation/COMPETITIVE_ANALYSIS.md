# Competitive Analysis - Accessible Medical Practice Software

## Research Summary

### Open-Source EHR Accessibility Study

A [PMC study on EHR accessibility](https://pmc.ncbi.nlm.nih.gov/articles/PMC10785889/) evaluated three major open-source EHRs for visually impaired users:

| System | Screen Reader Support | Keyboard Navigation | Overall |
|--------|----------------------|---------------------|---------|
| OpenEMR | Good | Partial | Accessible |
| OpenMRS | Good | Partial | Accessible |
| OSHERA VistA | Partial | Partial | Needs work |

**Key findings**:
- All tested with JAWS, NVDA, and VoiceOver
- Basic tasks (login, scheduling, demographics) worked well
- Room for improvement in keyboard navigation
- Text-to-speech generally functional

### OpenEMR Features (Inspiration)

[OpenEMR](https://www.open-emr.org/wiki/index.php/OpenEMR_Features) is the most feature-complete open-source option:

**UI/UX Features we should adopt**:
- Customizable dashboards with rearrangeable widgets
- Role-based interface layouts
- Quick links/shortcuts per user
- Patient Finder with multiple search fields
- Dated reminders system
- Clean, modern interface (v6+)

**Patient Management**:
- Full demographics
- Medical history tracking
- Appointment scheduling with reminders
- Treatment history
- Patient portal

**What's missing** (opportunities for HumanCare):
- True keyboard-first design with rebindable shortcuts
- Native accessibility (web-based has limitations)
- Low-vision theme system
- Offline-first with sync

### MedicalDirector Helix (Commercial)

[MedicalDirector Helix](https://www.medicaldirector.com/products/helix) offers:
- Keyboard shortcuts for common actions
- Abbreviations for quick entry
- Cloud-based

### Accessibility Best Practices from Research

From [Sigma Software's healthcare accessibility guide](https://sigma.software/about/media/accessibility-in-healthcare-apps):

1. **Adjustable font sizes** - Independent of system settings
2. **Color scheme options** - Multiple contrast levels
3. **Alternative input methods** - Keyboard, voice, gestures
4. **Clear navigation labels** - Concise, descriptive
5. **Important info always visible** - No hidden critical data
6. **High contrast mode** - Essential for low vision

## Feature Comparison Matrix

| Feature | OpenEMR | Helix | HumanCare (Planned) |
|---------|---------|-------|---------------------|
| Open Source | ✅ | ❌ | ✅ (planned) |
| Native App | ❌ (web) | ❌ (web) | ✅ |
| Full VoiceOver | Partial | Unknown | ✅ |
| Keyboard Shortcuts | Limited | Yes | ✅ Full + Custom |
| Low Vision Themes | Limited | Unknown | ✅ 5+ themes |
| Offline Mode | ❌ | ❌ | ✅ |
| iCloud Sync | ❌ | ❌ | ✅ |
| End-to-end Encryption | Partial | Unknown | ✅ |
| Custom Shortcut Binding | ❌ | ❌ | ✅ |
| macOS Native | ❌ | ❌ | ✅ |

## Differentiation Strategy

HumanCare will be the **only** patient management app that:

1. **Native macOS** with full VoiceOver from day one
2. **Keyboard-first** with 100% rebindable shortcuts
3. **Low-vision optimized** with 5+ high-contrast themes
4. **Privacy-first** with local encryption + iCloud sync
5. **Offline-capable** - works without internet
6. **App Store distribution** - easy install, automatic updates

## Sources

- [PMC - EHR Accessibility Study](https://pmc.ncbi.nlm.nih.gov/articles/PMC10785889/)
- [OpenEMR Features Wiki](https://www.open-emr.org/wiki/index.php/OpenEMR_Features)
- [OpenEMR Guide 2025](https://qiaben.com/exploring-openemrs-core-features-what-you-need-to-know/)
- [MedicalDirector Helix](https://www.medicaldirector.com/products/helix)
- [Sigma Software - Healthcare Accessibility](https://sigma.software/about/media/accessibility-in-healthcare-apps)
- [CapMinds - OpenEMR Guide](https://www.capminds.com/blog/the-ultimate-guide-to-openemr-features-benefits-and-complete-implementation-roadmap/)
