import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/helpers.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    // Wait a brief moment for the splash screen presentation (e.g., 1.5 seconds)
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    final token = await Api.readToken();
    if (!mounted) return;

    if (token == null) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    try {
      final response = await Api.get('/user')
          .timeout(const Duration(seconds: 10));
      if (!mounted) return;

      // Rule 4: Only a 401 may clear the token. handleUnauthorized handles this.
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      // 403: the token belongs to an account that cannot use the student app
      // (e.g. a department head, contract §1). Every screen would fail, so go to
      // login with an explanation instead of /home. Only a 401 may clear the
      // token (refactor rule 4), so it is kept; a student login replaces it.
      if (response.statusCode == 403) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(messageForCode('forbidden'))),
        );
        Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      // Bug A: 200 OK or any other non-401 error (e.g., 404, 429, 500, 503) preserves the session.
      // The token is KEPT, and the user is sent to the home screen.
      Navigator.pushReplacementNamed(context, '/home');
    } on SessionExpired {
      if (mounted) {
        await Api.expireSession(context);
        if (!mounted) return;
      }
    } on SocketException {
      // Bug B: Network exception is retryable and NEVER clears the session.
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } on TimeoutException {
      // Bug B: Timeout is retryable and NEVER clears the session.
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } catch (_) {
      // Bug B: Anything else (like http.ClientException) also preserves the session.
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/mascot_splash_icon.png',
                height: 180,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, AppColors.primaryDark],
                    ),
                  ),
                  child: const Icon(
                    Icons.assignment_turned_in_rounded,
                    size: 48,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Smart Service Request',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'نظام طلبات الخدمات الجامعية الذكي',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: Theme.of(context).colorScheme.primary,
                  strokeWidth: 3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
