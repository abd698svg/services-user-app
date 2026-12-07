import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import '../core/api.dart';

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
      final response = await Api.get('/user').timeout(const Duration(seconds: 10));
      if (!mounted) return;

      // Rule 4: Only a 401 may clear the token. handleUnauthorized handles this.
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      // Bug A: 200 OK or any non-401 error (e.g., 403, 404, 429, 500, 503) preserves the session.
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
        backgroundColor: const Color(0xFFFFFBF7),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated or Styled Logo Container
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x59EA580C),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.assignment_turned_in_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Smart Service Request',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1C1917),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'نظام طلبات الخدمات الجامعية الذكي',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 14,
                  color: Color(0xFF57534E),
                ),
              ),
              const SizedBox(height: 48),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: Color(0xFFF97316),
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
