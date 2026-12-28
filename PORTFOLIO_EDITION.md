# MediTrack — Portfolio edition

This is an improved copy of the previously reviewed Flutter project. The original is unchanged.

## Safe demo (no Firebase credentials needed)

From the project folder, using Flutter 3.50 or a compatible stable SDK:

```bash
flutter pub get
flutter run -d chrome --dart-define=MEDI_DEMO=true
```

For Android, choose a connected emulator or physical test device with `flutter devices`, then use its ID instead of `chrome`. The demo is an explicit session-only mode with fictional medicines, appointments and drug-label examples. The dashboard reset control restores the original fictional examples after confirmation. Upcoming/past filters, search and validated time controls help organize appointments. Past dates remain intact when editing an example. Fictional-only notices appear on entry forms. It does not initialize Firebase, request real notifications, upload medical files, use live OpenFDA or persist demo edits across reloads.

The main dashboard, saved medicine CRUD and search, appointments, and offline label search are the actual Flutter screens, not a generated mockup. In the label finder type `demo` to retrieve a clearly fictional example.

## Firebase mode

`flutter run` without the demo flag retains the live-mode path. Configure your own Firebase project with FlutterFire CLI using `FIREBASE_SETUP.md`; use a new isolated project/emulator and fictional data when testing. Live Storage may require a paid Firebase plan; this project does not enable billing or contain credentials. Deploy the provided Firestore/Storage rules only to your own test project following explicit review.

* The **My medicines** search filters saved records. **Drug label finder** queries public US FDA labels; an item saved in your account does not become an FDA label.
* The label service uses documented, field-specific literal searches, with explicit handling of invalid input, 400, 404, 429 and server/connection failures. No clinical recommendations are provided.
* In demo mode real notifications and private file upload are disabled. Full live Firebase integration, device notifications, and external catalog access should be independently tested before actual healthcare use.

## Tests

```bash
flutter analyze --no-fatal-infos
flutter test
```

The tests use mock FDA responses and fictional offline records. No user-patient data is included. Consult the verification report for observed results rather than assuming that an untested live feature is production-ready.
