# Architecture

## Layers

- `features/` owns screen-specific presentation and Riverpod state.
- `widgets/` contains reusable presentation widgets.
- `domain/` holds app models and repository contracts; it should not depend on Flutter widgets or storage packages.
- `data/` implements repository contracts and owns SQLite setup in `data/local/` and queries in `data/daos/`.
- `core/` holds cross-cutting configuration such as theme tokens.

Features depend on domain repository abstractions. Data implementations are supplied at the composition boundary, keeping persistence replaceable without moving storage logic into screens.

## Authentication

Sign In and Sign up are optional, deferred features. Onboarding and Home must remain reachable without authentication; resume creation and offline data must not be gated on a remote auth service.

## Offline persistence and Smart Phrase Bank

SQLite is the initial local store. Keep schema, migrations, foreign keys, indexes, seed data, and DAO queries in the data layer. The `bullet_library` Smart Phrase Bank and ATS checks run locally with deterministic rules. Do not add paid LLM APIs, runtime API keys, or network requirements for these features.

## Repository pattern and Web storage

Feature state consumes domain repository interfaces rather than DAOs or SQLite directly. The initial native implementation can use `sqflite`; a Web-compatible persistence adapter can later implement the same repository contracts and be selected by the composition layer. Keep domain models and feature behavior independent of the chosen storage engine.

## Theme and fonts

Palette and CV font-family tokens live in `lib/core/theme/`. The family names are design tokens; font assets or a font-loading package can be added when the UI implementation is scheduled.
