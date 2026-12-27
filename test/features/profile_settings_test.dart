import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/features/notifications/local_notification_gateway.dart';
import 'package:cv_thread/features/notifications/notification_preferences.dart';
import 'package:cv_thread/features/profile/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'profile actions stay honest and notification settings are local',
        (tester) async {
      final gateway = _MemoryNotificationGateway();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      String? copiedText;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText =
          (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      });
      addTearDown(
            () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      late _MemoryNotificationPreferences preferences;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationPreferencesProvider.overrideWith(() {
              preferences = _MemoryNotificationPreferences();
              return preferences;
            }),
            localNotificationGatewayProvider.overrideWithValue(gateway),
          ],
          child: MaterialApp(theme: AppTheme.dark, home: const ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Language'));
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      expect(
        find.text('Skill Studio currently uses English throughout the app.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Notifications'));
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notifications_preference')));
      await tester.pumpAndSettle();
      expect(preferences.enabled, isTrue);
      expect(gateway.permissionRequests, 1);
      await tester.tap(
        find.byKey(const ValueKey('draft_reminders_preference')),
      );
      await tester.pumpAndSettle();
      expect(preferences.draftRemindersEnabled, isTrue);
      expect(gateway.scheduledReminders, 1);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Help'));
      await tester.tap(find.text('Help'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('choose a template before entering details'),
        findsOneWidget,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Privacy policy'));
      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'https://sites.google.com/view/skill-studio-privacy',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('copy_privacy_policy')));
      await tester.pumpAndSettle();
      expect(copiedText, 'https://sites.google.com/view/skill-studio-privacy');

      await tester.ensureVisible(find.text('Rate the app'));
      await tester.pumpAndSettle();
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rate the app'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('The app store listing is not configured yet.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

class _MemoryNotificationPreferences extends NotificationPreferencesNotifier {
  bool enabled = false;
  bool draftRemindersEnabled = false;

  @override
  Future<NotificationPreferences> build() async {
    return const NotificationPreferences(
      enabled: false,
      draftRemindersEnabled: false,
    );
  }

  @override
  Future<void> setEnabled(bool value) async {
    enabled = value;
    draftRemindersEnabled = value && draftRemindersEnabled;
    state = AsyncData(
      NotificationPreferences(
        enabled: enabled,
        draftRemindersEnabled: draftRemindersEnabled,
      ),
    );
  }

  @override
  Future<void> setDraftRemindersEnabled(bool value) async {
    draftRemindersEnabled = value;
    state = AsyncData(
      NotificationPreferences(
        enabled: enabled,
        draftRemindersEnabled: draftRemindersEnabled,
      ),
    );
  }
}

class _MemoryNotificationGateway implements LocalNotificationGateway {
  int permissionRequests = 0;
  int scheduledReminders = 0;
  int cancelledReminders = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> showExportCompleted(
      String format, {
        String? uri,
        String? mimeType,
      }) async {}

  @override
  Future<void> scheduleDraftReminder() async {
    scheduledReminders++;
  }

  @override
  Future<void> cancelDraftReminder() async {
    cancelledReminders++;
  }
}
