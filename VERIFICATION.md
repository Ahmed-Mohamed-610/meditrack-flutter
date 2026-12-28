# Verification — MediTrack portfolio edition

## Quality revision — 28 December 2026

Official Flutter 3.50.4 / Dart 3.14.4:

- The baseline 20 tests passed unchanged before revisions. Added 7 tests for date/time parsing and ordering, upcoming/past search, reset propagation, full appointment/reset navigation, disabled file storage, and preserving a historical date on a 390px widget viewport.
- `flutter analyze --no-fatal-infos` exited 0; no errors or warnings. Seventeen informational notices concern legacy Material imports maintained for the project's existing compatibility.
- `flutter test --reporter expanded` — **27/27 passed**.
- `flutter build web --release --dart-define=MEDI_DEMO=true --base-href /portfolio/demos/meditrack/ --no-wasm-dry-run --no-web-resources-cdn` — succeeded. A compact JavaScript release retains the existing 26-file portfolio structure and a relative base path.
- Actual compiled browser verification in Chromium: desktop 1200 × 1000, mobile 390 × 844, dashboard, appointment Upcoming/Past filtering and confirmed demo reset. No uncaught browser errors, failed HTTP responses, or external network requests.
- Actual screenshots are stored in `portfolio/`. All shown data is fictional and no personal health information or user credentials were accessed.

No actual Firebase configuration, live drug-label calls, clinical recommendations, storage uploads or device notification tests were performed in this quality revision.

## Original portfolio edition verification

Observed 28 December 2026, using official Flutter 3.50.4 / Dart 3.14.4.

- `flutter pub get` — succeeded.
- `flutter test --reporter expanded` — **20 tests passed**. Tests exercise original data parser and notification ID tests, exact FDA request encoding, 400/404/429/503/malformed payload handling, deduplication, offline repository CRUD, actual Flutter widget navigation and search separation, narrow 390 × 844 mobile layout and medicine form save, concurrent and repeated subscriptions to the same stream, and responsive dashboard remounts during scrolling and 390/500/860 pixel viewport changes.
- A browser preview of the first release exposed a single-subscription stream error after the dashboard overview remounted. The v2 repository uses a fresh per-listener subscription with an initial snapshot; the Firebase implementation also starts a fresh query per listener. Regression tests reproduce repeated listeners and viewport changes.
- A real mobile test caught an inherited bottom-sheet TextEditingController disposal crash. The fix waits for the route to be removed from the overlay before disposing controllers; the rerun passed.
- `flutter analyze --no-fatal-infos` — exit 0; no errors or warnings. Informational notices remain about the legacy Flutter Material library import on newer Flutter 3.50; imports retained for backward compatibility with the existing Flutter project.
- `dart run tool/fda_smoke.dart` — the live Dart HTTP service returned 16 label records from the fixed public reference query. Results change over time. This confirms the revised field-specific request works on that example, not every possible brand or network/device.
- `flutter build web --release --dart-define=MEDI_DEMO=true` — JavaScript web release built successfully. An upstream timezone plugin warning was observed for Wasm dry-run; Wasm is not claimed.
- The dashboard image is a real rendering of the actual Flutter widget tree via the Flutter engine (see `tool/portfolio_capture_test.dart`) with fictional data only. Not an AI mockup. A local browser preview attempt could not connect to the local server; no claim of browser UI verification is made by that attempt.
- Live Firebase Authentication/Firestore/Storage and physical-device notification delivery were not tested in this isolated run. Medical record storage is deliberately disabled in the demo. No Firebase credentials, patient data, real notifications, storage uploads, or billing change were used.
