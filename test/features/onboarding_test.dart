import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/features/onboarding/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('onboarding advances through three slides before starting', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const OnboardingScreen(),
        routes: {
          '/home': (context) => const Scaffold(body: Text('Home destination')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your story,\nbeautifully written.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('onboarding_next')));
    await tester.pumpAndSettle();

    expect(find.text('Smart help,\nthat works offline.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('onboarding_next')));
    await tester.pumpAndSettle();

    expect(find.text('Ready to share,\nyour way.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('onboarding_next')));
    await tester.pumpAndSettle();

    expect(find.text('Home destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
