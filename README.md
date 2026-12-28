# MediTrack | Flutter health organizer

[![Automated verification](https://github.com/Ahmed-Mohamed-610/meditrack-flutter/actions/workflows/quality.yml/badge.svg?branch=main)](https://github.com/Ahmed-Mohamed-610/meditrack-flutter/actions/workflows/quality.yml) · [Open live demo](https://ahmed-mohamed-610.github.io/portfolio/demos/meditrack/)

MediTrack is an academic Flutter project for organizing medicine schedules, appointments, and medical records. The portfolio edition offers a self-contained fictional demo and a separate configurable Firebase mode. It is not a medical device, clinical recommendation system, or production healthcare application.

![Actual Flutter dashboard with fictional demo data](portfolio/MediTrack_Dashboard.png)

[Open the public fictional web demo](https://ahmed-mohamed-610.github.io/portfolio/demos/meditrack/) (no account or real health data).

## Run the safe demo

Requirements: Flutter stable (verified with Flutter 3.50.4 / Dart 3.14.4) and Chrome. For Android, install the Android SDK and Java 17 and connect a device or emulator.

```sh
flutter pub get
flutter run -d chrome --dart-define=MEDI_DEMO=true
```

For Android, list device IDs using `flutter devices` and substitute your device ID for `chrome`. No Firebase account, remote storage, API key, or real medication reminder is needed in demo mode. All demo records are fictional, session-only, and disappear on restart/reload. Use the dashboard reset icon to restore the fictional starting state after confirming. Do not enter personal or medical information into demo forms. Type `demo` in **Drug label finder** for the fictional example. Use **My medicines** to search personal saved entries independently of the external label finder.

To build a static JavaScript demo:

```sh
flutter build web --release --dart-define=MEDI_DEMO=true --no-wasm-dry-run --no-web-resources-cdn
```

Serve the generated `build/web` over HTTP. For subdirectory hosting, use the matching `--base-href /your-subdirectory/` option.

## Features and architecture

- Responsive dashboard with counts, active medicines and upcoming visits.
- Fictional offline medicine and appointment CRUD, filtering, and clearly separated label lookup.
- Appointment search by clinic/provider and specialty, upcoming/past filters, calendar-day sorting and validated time selection. Past appointment edits retain their original date.
- Explicit fictional-only notices, confirmed reset, responsive lists and bounded input lengths. Demo edits never issue notifications, upload files or contact external services.
- Firebase mode: authentication, user-scoped Firestore repositories, private Storage records, public US FDA drug-label lookup.
- Reusable per-listener stream subscriptions; safe scrolling and responsive re-layout.
- Provider-managed state; typed models and separate repository/service layers.
- Daily local reminders on supported Android devices in configured live mode; not scheduled on Web, in demo mode, or for non-daily frequency.

Source begins in `lib/main.dart`; see `lib/screens/`, `lib/models/`, `lib/services/`, `lib/providers/`, and `test/`. The snapshot is an actual Flutter widget-engine rendering, not a generated design mock-up.

## Optional Firebase configuration

The repository contains only a nonfunctional `lib/firebase_options.dart` placeholder. Do not commit actual project configuration, account credentials, real medical files, or patient data. Use a separate test project with fictional records, review the security rules, and inspect every generated change before committing. See [FIREBASE_SETUP.md](FIREBASE_SETUP.md) for local-only setup. Firebase services and storage may carry costs. Do not enable billing solely to view this portfolio demo.

## Verification

```sh
flutter analyze --no-fatal-infos
flutter test --reporter expanded
```

The [current CI run history](https://github.com/Ahmed-Mohamed-610/meditrack-flutter/actions/workflows/quality.yml) covers the updated parser, including multi-paragraph warnings. Label excerpts are for software demonstration only and may be incomplete.

Previous browser verification used a build with 27 passing Flutter tests. Analysis found no errors or warnings. The JavaScript web release built successfully. Tests cover repository CRUD, concurrent and repeated stream subscriptions, responsive mobile scrolling and resizing, appointment time/date ordering and past-history edits, confirmed fictional reset and simulated drug-label API outcomes. The compiled browser release was independently exercised on 1200 × 1000 desktop and 390 × 844 mobile viewports without failed HTTP requests, external requests or uncaught errors. See [VERIFICATION.md](VERIFICATION.md) for scope and results.

Live Firebase Authentication/Firestore/Storage and physical-device notification delivery were not exercised in the isolated verification. The example rules are not a substitute for a security, privacy, accessibility, or clinical deployment review. Actual medical document storage is disabled in demo mode. No medical advice is provided.

## Actual browser screenshots

![Appointment planner with fictional session data](portfolio/MediTrack_Appointments_Updated.png)

![Responsive mobile fictional demo](portfolio/MediTrack_Mobile_Updated.png)

## Project history

This repository is an improved edition of the original student coursework project. The portfolio revision included code review, debugging, interface refinement, documentation, and additional automated tests. The original submission is preserved separately. The published source includes no private account data or credentials.
