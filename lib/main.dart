import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/resumes_list/resumes_home_screen.dart';

void main() {
  runApp(const ProviderScope(child: CvThreadApp()));
}

class CvThreadApp extends StatelessWidget {
  const CvThreadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CV Thread',
      theme: AppTheme.dark,
      initialRoute: '/onboarding',
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/home': (context) => const ResumesHomeScreen(),
      },
    );
  }
}
