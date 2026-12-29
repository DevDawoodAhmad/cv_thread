import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/daos/app_preferences_dao.dart';
import 'data/local/app_database.dart';
import 'features/notifications/local_notification_gateway.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/main_shell_screen.dart';

const _onboardingDoneKey = 'onboarding_done';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var onboardingDone = false;
  try {
    final database = await AppDatabase.instance.database;
    onboardingDone = await AppPreferencesDao(
      database,
    ).getBool(_onboardingDoneKey);
  } catch (error) {
    debugPrint('Could not read the onboarding setting: $error');
  }
  runApp(
    ProviderScope(
      child: CvThreadApp(
        initialRoute: onboardingDone ? '/home' : '/onboarding',
      ),
    ),
  );
  await FlutterLocalNotificationGateway().openFromLaunch();
}

Future<void> _saveOnboardingDone() async {
  try {
    final database = await AppDatabase.instance.database;
    await AppPreferencesDao(database).setBool(_onboardingDoneKey, true);
  } catch (error) {
    debugPrint('Could not save the onboarding setting: $error');
  }
}

class CvThreadApp extends StatelessWidget {
  const CvThreadApp({this.initialRoute = '/onboarding', super.key});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      // Slightly smaller text everywhere, still following the phone's setting.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final scale = (media.textScaler.scale(100) / 100 * 0.9).clamp(0.85, 1.3);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        );
      },
      initialRoute: initialRoute,
      // Without this, "/home" would also push "/" and its parents.
      onGenerateInitialRoutes: (route) => [
        MaterialPageRoute<void>(
          settings: RouteSettings(name: route),
          builder: (context) => route == '/home'
              ? const MainShellScreen(showTour: true)
              : const OnboardingScreen(onFinished: _saveOnboardingDone),
        ),
      ],
      routes: {
        '/onboarding': (context) =>
        const OnboardingScreen(onFinished: _saveOnboardingDone),
        '/home': (context) => const MainShellScreen(showTour: true),
      },
    );
  }
}