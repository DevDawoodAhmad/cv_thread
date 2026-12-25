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

## Slice 9 — Custom Sections, Offline Import & Release Readiness

- Users can add, rename, delete only empty custom sections, and reorder saved sections. Section titles and `sort_order` use the existing SQLite `sections` table; no tables or columns were removed or added. The editor normalizes legacy default ordering once when converting the old Summary layout, then preserves user-saved order.
- Local resume backup/import uses a versioned JSON format that preserves styling, section/entry/bullet order, and optional photo bytes; plain-text paste creates a new draft with validation errors. The workflow is offline and independent of cloud sync. Export also offers a JSON backup action.
- Added deterministic Concise and Impact-Focused bullet rewrites. Long PDF exports paginate with `MultiPage`, and DOCX retains later content and compact skill tables.
- Centralized Skill Studio name, privacy URL, support email, and validated optional Play Store rating URL in `AppConfig`. Language is honestly labeled English; no unfinished code markers remain in `lib/`.
- **Viva Q&A:** How does section ordering survive app restarts and remain aligned in exports? *Each section stores `sort_order` in SQLite; preview/PDF/DOCX sort from the same saved order, while legacy default order is normalized during the initial editor conversion.* How is JSON backup different from cloud sync? *It serializes a resume locally for explicit offline save/restore; it sends no data to a server and does not synchronize changes automatically.*
- **Verification:** `flutter analyze --no-pub` reports no issues; `flutter test --no-pub --concurrency=1 --timeout 2m` passes all 48 tests, including custom-section CRUD/order, offline import, deterministic rewrites, and long-CV PDF/DOCX coverage.
- **Notion Sync Note:** Record custom-section CRUD/reordering on the existing schema, empty-section deletion guard, offline JSON/text import and JSON backup, local rewrite presets, multi-page PDF/DOCX integrity, centralized release config, and the final analyzer/test outcomes.

## Slice 10 — UI Parity, Date Validation & Release Readiness

- Home Smart Tools cards now stretch to equal heights on narrow screens, and the bottom template strip is removed from the five-step details editor; template changes remain available in the pre-create gallery and Preview. Timeline remains the canonical template label.
- Date pickers use explicit high-contrast selected-day colors. Earlier end dates are rejected with an inline error, moving a start date past the current end clears it, and Education displays non-blocking warnings for inverted ranges, overlaps, and gaps over two years.
- Preview, PDF, and DOCX now apply visible Timeline markers, Photo Header geometry/photo gating, split-sidebar accents, and the active accent color. Added a local-only cover-letter PDF builder/export; it uses the device print/save flow and makes no network calls.
- No migration was required: Slice 10 adds no persisted fields or tables and leaves the existing SQLite schema and notification preferences intact.
- **Viva Q&A:** Why is a date-order error enforced while education gaps are only warnings? *A reversed range is internally inconsistent and should not be saved, while education gaps can be intentional and deserve user context rather than a hard block.* Why was no SQLite migration added? *The feature changes are presentation/validation/export behavior and do not add persisted data; keeping schema v3 avoids unnecessary migration risk.*
- **Verification:** `flutter analyze --no-pub` reports no issues; `flutter test --no-pub --concurrency=1 --timeout 2m` passes all 54 tests, including narrow Home card geometry, picker contrast/date rejection, education warnings, export template styling, and offline cover-letter PDF generation.
- **Notion Sync Note:** Track the editor/gallery/Preview template-switching boundary, date-order guard and optional education-gap hints, template-specific Preview/PDF/DOCX treatments, local cover-letter PDF workflow, and the unchanged SQLite v3 schema.

## Slice 10.5 — Android Release, Export Retention & Startup Polish

- Resume PDF verification now decompresses rendered content streams and checks that Personal summary/headline, Education, Experience, Skills, Extras, and a custom section all survive alongside DOCX output. Preview contact strings and role recommendation content have narrow-width wrapping/ellipsis guards.
- Home's gallery-based create path now opens the editor immediately. Resume and editor async providers retain prior values during refresh, avoiding unnecessary loading flashes; SQLite remains lazy and reuses its open future, and phrase seeds remain create-only.
- Smart Phrase search now supports case-insensitive, multi-token word-prefix matching locally in SQLite, with a specific no-results suggestion. ATS checklist scores show earned/maximum points per visible item and are tested against the report totals.
- Android package and launcher label are documented as distinct stable identities. Release builds no longer use the debug signing key; `android/key.properties` is ignored and local publisher credentials are required for Play upload. The displayed app name and Flutter package description are aligned to Skill Studio.
- No migration or external service was added; all phrase search, resume data, exports, and preferences remain local.
- **Viva Q&A:** Why preserve prior AsyncValue state during reloads? *It keeps already-rendered resume data visible while background refresh work runs, reducing spinner flashes without hiding errors.* Why does the Android release build not use the debug key? *Play uploads require a publisher-controlled stable signing identity, so debug credentials must never be treated as production signing.*
- **Verification:** Pending Slice 10.5 full analyzer, test suite, and Android release-bundle build.
- **Notion Sync Note:** Record PDF body-content retention, prefix token search, create-to-editor navigation, non-blocking refresh behavior, responsive overflow guards, stable Android identity, and release-signing credentials kept outside Git.
