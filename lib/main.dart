import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'providers/health_provider.dart';
import 'ui/screens/maintenance_screen.dart';
import 'ui/screens/startup_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialization
  await Firebase.initializeApp();

  // Lock orientation to portrait for the MVP
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Set system UI overlay style for dark theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0D0F14),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(
    const ProviderScope(
      child: BreakdownMapApp(),
    ),
  );
}

class BreakdownMapApp extends ConsumerWidget {
  const BreakdownMapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final healthState = ref.watch(backendHealthProvider);

    return healthState.when(
      data: (isUp) {
        if (!isUp) {
          return MaterialApp(
            title: 'BreakdownMap',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            home: const MaintenanceScreen(),
          );
        }

        return MaterialApp(
          title: 'BreakdownMap',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: const StartupGate(),
        );
      },
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (_, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const MaintenanceScreen(),
      ),
    );
  }
}

