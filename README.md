# Skill Studio

Skill Studio is an offline-first Flutter app for creating, previewing, and
exporting resumes. Resume content, templates, phrase suggestions, and ATS
checks remain on-device; PDF, DOCX, and JSON backup workflows do not require a
cloud service.

## App identity

- **Displayed app name:** Skill Studio
- **Flutter package/workspace slug:** `cv_thread` (internal build identity)
- **Android application ID:** `com.dmj.cvthread.cv_thread`
- **Android launcher label:** Skill Studio
- **iOS bundle identifier:** `com.dmj.cvthread.cvThread`

Android and iOS use platform-specific bundle identifiers. Keep each identifier
stable after publishing on its respective store; changing one can create a
different store listing or prevent upgrades. The package slug is not the
display name or store listing name.

## Local development

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

For Android, keep the publisher's private signing properties in
`android/key.properties` with `storeFile`, `storePassword`, `keyAlias`, and
`keyPassword`. When the file is absent, Gradle does not sign release builds
with the debug key; configure the publisher's key before uploading to Play.
Never commit signing keys or passwords. Configure the matching private signing
identity in Xcode for iOS releases.
