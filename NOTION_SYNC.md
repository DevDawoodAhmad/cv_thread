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

## Slice 7 — Completeness, Template Expansion, Photo Support & Export Parity

- Expanded the catalog to eight categorized templates with per-template photo support metadata; thumbnails scale inside clipped, aspect-aware cards and the picker is covered at a narrow viewport.
- Added optional JPG/PNG profile photos, persisted under the app documents directory and referenced from Personal details. The additive SQLite v1→v2 migration adds `photo_path` and `include_photo` to entries without dropping existing data; ATS-clean templates omit photos.
- Preview, ATS evaluation, PDF, and DOCX now use normalized visible/ordered sections with empty entries and bullets pruned from output only. Export dates normalize to `MMM yyyy`, current roles display `Present`, date order is checked before editor saves, and filenames remove repeated PDF/DOCX extensions.
- MAD alignment: clean separation of editor data from presentation projections, forward-only SQLite schema evolution, local platform image selection/storage, OpenXML image relationships, responsive Flutter layouts, and focused regression tests.
- **Viva Q&A:** Why add columns instead of rebuilding SQLite tables? *An additive migration preserves existing rows and keeps prior DAOs/repositories compatible.* How do ATS templates handle a saved photo? *Template metadata prevents photo rendering/export while retaining the local photo for supported layouts.*
- **Verification:** `flutter analyze --no-pub` reports no issues. `flutter test --no-pub --concurrency=1 --timeout 2m` passes all 28 tests; the narrow picker and long-content preview regression tests pass without overflow.
- **Notion Sync Note:** Record the eight templates and supported-photo matrix. Document the v2 additive photo-field migration and local documents storage. Note that preview/ATS/PDF/DOCX share output pruning, section order, and normalized dates. Track the analyzer and full-suite results with the Slice 7 verification.

## Slice 8 — Template-First UX, Recommendations & Local Notifications

- Create now selects a template before opening resume details, and the Preview/Editor keep a captioned horizontal template strip available for immediate switching. Template metadata identifies supported photos, ATS/no-photo layouts, and column count.
- Added deterministic role/skill recommendations for professional links, Smart Phrase priority, and section nudges. Suggestions remain optional; electrical recommendations do not assume GitHub. Inline bracket placeholders can be replaced from the local phrase library, and exports flag remaining tokens with a direct editor jump.
- PDF and DOCX use the saved template, accent, ordered/pruned output projection, normalized dates, compact two-column skill rows, and supported local profile photos; ATS layouts omit photos. Filenames strip invalid characters and repeated PDF/DOCX extensions.
- Added only the local `app_preferences` table in SQLite v3; the v2→v3 migration preserves all resume tables and content. Notification preferences are local, opt-in, permission-gated, and use only on-device export notices and optional inexact daily reminders (no FCM or push service).
- Profile keeps its dark-teal hierarchy, identifies English as the current app language, and provides Help, Privacy policy with copy fallback, notification controls, and a guarded store-link action.
- MAD alignment: template-first composition, deterministic offline recommendation data, additive schema evolution, platform-local notifications, and export-format parity.
- **Viva Q&A:** Why are role links and section nudges optional? *Recommendations are local suggestions only; users can ignore them without affecting required fields or validation.* How does notification opt-in remain offline? *A local preference gates Android/iOS device notifications; no push endpoint, service, or runtime key exists.*
- **Verification:** `flutter analyze --no-pub` reports no issues; `flutter test --no-pub --concurrency=1 --timeout 2m` passes all 38 tests. `flutter build apk --debug --no-pub` successfully builds the Android debug APK.
- **Notion Sync Note:** Track the eight template choices and selector strip; the role/skill recommendation and placeholder workflow; PDF/DOCX filename, photo, date, and skill-table parity; SQLite v3’s additive preferences table; and the local-only notification permission/reminder behavior.
