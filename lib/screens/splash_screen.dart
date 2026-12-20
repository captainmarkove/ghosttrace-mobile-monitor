// First screen. Shows the logo for a moment, then opens the login screen.

import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/login');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 5),
            const AppLogo(size: 76),
            const SizedBox(height: 22),
            const Text(
              'GhostTrace',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5),
            ),
            const SizedBox(height: 6),
            const Text(
              'Mobile Monitor',
              style: TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
            const Spacer(flex: 4),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
            const SizedBox(height: 18),
            Text(
              'Connecting to detection pipeline',
              style: AppTheme.mono(size: 11.5, color: AppColors.textFaint),
            ),
            const SizedBox(height: 36),
            const Text(
              'CSC303 · Mobile Application Development',
              style: TextStyle(fontSize: 11.5, color: AppColors.textFaint),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
