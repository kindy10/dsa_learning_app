import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';

/// The entry point of the application.
/// Marked as async so we can initialize Firebase before launching the UI.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const DsaLearningApp());
}

/// Root widget listening to `AppTheme.themeMode` so Light/Dark mode updates
/// instantly across the entire app without resetting auth state.
class DsaLearningApp extends StatelessWidget {
  const DsaLearningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'DSA Learning',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: const _AuthGate(),
        );
      },
    );
  }
}

/// Caches the `authStateChanges()` stream so toggling Dark Mode never
/// re-subscribes to Firebase Auth or resets `MainShell` back to the Home tab.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = FirebaseAuth.instance.authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: AppTheme.accent(context),
              ),
            ),
          );
        }

        if (snapshot.hasData) {
          return const MainShell();
        }

        return const AuthScreen();
      },
    );
  }
}