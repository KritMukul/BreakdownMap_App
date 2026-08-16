import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import 'login_screen.dart';
import 'main_screen.dart';
import 'splash_screen.dart';

/// Decides which screen the app shows.
///
/// There are only three, so there is no routing library and no list of named
/// routes. This widget simply picks one:
///
///   1. The splash screen for the first couple of seconds.
///   2. The login screen if nobody is signed in.
///   3. The map if they are.
///
/// Because it watches the login state, signing in or out swaps the screen by
/// itself. No screen has to push or pop anything after logging in.
class StartupGate extends ConsumerStatefulWidget {
  const StartupGate({super.key});

  @override
  ConsumerState<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends ConsumerState<StartupGate> {
  bool _showSplash = true;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();

    // Give the splash animation time to play, then move on.
    _splashTimer = Timer(const Duration(milliseconds: 2500), () {
      // The user may have left the app before this fires, and calling
      // setState on a widget that is gone throws.
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) return const SplashScreen();

    final isLoggedIn = ref.watch(isAuthenticatedProvider);

    return isLoggedIn ? const MainScreen() : const LoginScreen();
  }
}
