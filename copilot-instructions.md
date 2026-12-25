# Skill Studio — Repo Instructions for Copilot CLI & IDE

## Workspace & Constraints
- Workspace/package slug: `cv_thread` (Flutter/Dart Skill Studio resume builder).
- Cost constraint: $0/month recurring cost for client. NO paid LLM/AI APIs at runtime. Use offline SQLite `bullet_library` (Smart Phrase Bank) + rule-based ATS checks.
- Database project: Normalized SQLite (sqflite) with PRAGMA foreign_keys = ON, ON DELETE CASCADE, indexes, migrations, and seed data.
- Course alignment: MAD Theory & Lab (CSMA-424 / CSMA-424-L, Weeks 10–16): Clean Architecture, Riverpod state, image_picker, animations, unit & widget tests, DevTools profiling, optional Crashlytics hook, CI/CD, release .aab.
- Notion Student Pack workflow: Keep project docs, ERD/migration logs, client handoff checks, and final-exam viva notes mirrored in Notion (do not store secrets or API keys in docs).

## Design & Figma Reference
- Reference Figma link: https://www.figma.com/design/KodTutAUVlvTOUu3lpCv3D/Untitled?node-id=2185-365&t=W7MRXQoCnLwIWZqd-1
- Core screens: Resumes Home, Template Picker (1-col ATS, 2-col split, minimalist tech), Stepper Editor, Live Preview (with pagination markers), Export/Share (selectable-text PDF).
- Palette: White/slate-gray chrome, deep navy #1E3A5F accents, open-licensed Google Fonts (Inter, Merriweather, Roboto Mono).

## Working & Teaching Rules
- Execute ONE vertical slice at a time; ask before destructive changes or adding paid dependencies.
- After every slice, output a short **Exam & Lab Tutor Brief**:
  1. Key concepts mapped to MAD Theory/Lab & DB viva questions.
  2. Why this design/query/widget was chosen over alternatives.
  3. 2 likely viva/exam questions + 1-line answers.
  4. A Notion Sync Note (what 3–5 lines to paste into your Notion tracker).