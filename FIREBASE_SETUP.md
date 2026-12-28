# Optional local Firebase test configuration

The safe portfolio demo does not require Firebase.

1. Create your own isolated Firebase test project with fictional data. Verify the project you are configuring. Review pricing; do not enable billing merely for the demo.
2. Enable Email/Password Authentication and create a test Firestore database. Configure Storage only if you explicitly want to test document upload.
3. Install Firebase CLI and sign in to your own authorized account. Install the FlutterFire CLI:

   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,web
   ```

4. Select your isolated test project; FlutterFire replaces the checked-in placeholder `lib/firebase_options.dart`. Android app ID: `com.example.meditrack`.
5. Review `firestore.rules` and `storage.rules` carefully and deploy only to your own authorized test project if appropriate.
6. Start the configured mode with `flutter run -d chrome`. Use only fictional records.

**Never commit the generated Firebase configuration.** FlutterFire can replace the tracked placeholder and modify build scripts or `firebase.json`. Make this configuration in a separate local working copy. Before publishing changes, inspect `git diff` and restore the placeholder (and other generated configuration) with `git restore lib/firebase_options.dart` after backing up your local test configuration if needed. The standard demo needs no configuration. The repository excludes common generated service and key files.
