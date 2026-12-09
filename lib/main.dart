import 'package:flutter/material.dart';

import 'core/app_theme.dart';

// Import all screens
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/my_requests_screen.dart';
import 'screens/request_details_screen.dart';
import 'screens/new_request_screen.dart';
import 'screens/clarification_screen.dart';
import 'screens/ai_analysis_screen.dart';
import 'screens/confirm_submission_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/change_password_screen.dart';

void main() {
  runApp(const SmartServiceApp());
}

class SmartServiceApp extends StatelessWidget {
  const SmartServiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Service Request',
      debugShowCheckedModeBanner: false,

      // 1. Define the global theme.
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,

      // 2. App starts at the Splash Screen
      initialRoute: '/',

      // 3. Global Routing
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
        '/my_requests': (context) => const MyRequestsScreen(),
        '/request_details': (context) => const RequestDetailsScreen(),
        '/new_request': (context) => const NewRequestScreen(),
        '/clarification': (context) => const ClarificationScreen(),
        '/ai_analysis': (context) => const AiAnalysisScreen(),
        '/confirm_submission': (context) => const ConfirmSubmissionScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/edit_profile': (context) => const EditProfileScreen(),
        '/change_password': (context) => const ChangePasswordScreen(),
      },

      // 4. Force RTL for the entire app (Arabic interface)
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
    );
  }
}
