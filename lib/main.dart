import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'screens/firebase_setup_screen.dart';
import 'screens/home_screen.dart';
import 'services/care_repository.dart';
import 'services/demo_care_repository.dart';
import 'services/firestore_service.dart';
import 'services/notification_service.dart';

const _demoMode = bool.fromEnvironment('MEDI_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_demoMode) {
    // A deliberate, isolated entry mode: never initializes Firebase or
    // notification plugins, and only uses fictional session data.
    runApp(const MediTrackApp(demoMode: true));
    return;
  }
  Object? firebaseError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    firebaseError = error;
  }

  if (firebaseError == null &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android) {
    try {
      await NotificationService.instance.initialize();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'MediTrack notifications',
          context: ErrorDescription('while initializing local reminders'),
        ),
      );
    }
  }
  runApp(MediTrackApp(firebaseError: firebaseError));
}

class MediTrackApp extends StatelessWidget {
  const MediTrackApp({super.key, this.firebaseError, this.demoMode = false});
  final Object? firebaseError;
  final bool demoMode;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF176B63),
      brightness: Brightness.light,
      primary: const Color(0xFF176B63),
      surface: Colors.white,
    );
    final app = MaterialApp(
      title: 'MediTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFFF3F7F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF3F7F6),
          foregroundColor: Color(0xFF162E2B),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE7E3)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE7E3)),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFDCE7E3)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: demoMode
          ? const HomeScreen(demoMode: true)
          : firebaseError == null
              ? const AuthGate()
              : FirebaseSetupScreen(error: firebaseError!),
    );
    if (!demoMode && firebaseError != null) return app;
    return Provider<CareRepository>(
      create: (_) => demoMode ? DemoCareRepository() : FirestoreService(),
      dispose: (_, repository) => repository.dispose(),
      child: app,
    );
  }
}
