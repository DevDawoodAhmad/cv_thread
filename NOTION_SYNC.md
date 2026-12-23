# Notion Sync

- Slice 0 bootstraps the Flutter app for Android, iOS, and Web with the `cv_thread` package identity.
- Architecture separates feature state, domain repository contracts, and data/SQLite implementations.
- Sign In and Sign up remain optional; the Smart Phrase Bank and ATS checks are local, deterministic, and zero-cost.
- MAD alignment: Clean Architecture, Riverpod setup, SQLite/DAO boundaries, and a multi-platform Flutter project.

## Slice 6 — Device QA and Release Polish

- Onboarding now presents three navigable slides for guided CV creation, offline writing and ATS tools, and PDF/Word export; Skip and Get started open Home without authentication.
- Active bottom-navigation styling and default/focused input borders use the dark-teal theme. Experience, Education, and Extras date fields open a themed date picker and save month values as `YYYY-MM`; current roles clear and disable their end date.
- The four template previews are visually distinct and indicate A4 as the recommended page size.
- Word export builds a standards-based OpenXML `.docx` archive locally from saved resume sections, entries, and bullets, then shares/downloads the generated file through `share_plus`. PDF export remains selectable-text and offline.
- Profile settings now respond to taps, including a local-storage privacy explanation. The app display and export metadata use Skill Studio branding.
- MAD alignment: PageView onboarding, Material date picker theming, OpenXML/ZIP document structure, offline file sharing, and focused widget/unit tests.
- Physical-device QA on Infinix X655C surfaced and fixed the onboarding's compact-height constraint. A later navigation exposed overflow in the Executive thumbnail; its miniature content was reduced and a compact-card regression test was added. Rerun `flutter test test/features/templates_preview_test.dart` and launch `flutter run --debug -d 054782504Q000900` to finish validating the latest thumbnail adjustment.
