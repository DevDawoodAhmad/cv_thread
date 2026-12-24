import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

abstract interface class LocalNotificationGateway {
  Future<bool> requestPermission();

  Future<void> showExportCompleted(String format);

  Future<void> scheduleDraftReminder();

  Future<void> cancelDraftReminder();
}

class FlutterLocalNotificationGateway implements LocalNotificationGateway {
  FlutterLocalNotificationGateway({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialization;

  Future<void> _ensureInitialized() {
    return _initialization ??= _plugin
        .initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            iOS: DarwinInitializationSettings(),
          ),
        )
        .then((_) {});
  }

  @override
  Future<bool> requestPermission() async {
    if (!_supportsNotifications) {
      return false;
    }
    await _ensureInitialized();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ==
          true;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: false, sound: false) ==
        true;
  }

  @override
  Future<void> showExportCompleted(String format) async {
    if (!_supportsNotifications) {
      return;
    }
    await _ensureInitialized();
    await _plugin.show(
      id: 8200,
      title: 'Export ready',
      body: 'Your $format export is ready to share or save.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'export_status',
          'Export status',
          channelDescription: 'Local status for completed resume exports.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  @override
  Future<void> scheduleDraftReminder() async {
    if (!_supportsNotifications) {
      return;
    }
    await _ensureInitialized();
    await _plugin.periodicallyShow(
      id: 8201,
      title: 'Continue your CV',
      body: 'Your draft is saved locally whenever you are ready.',
      repeatInterval: RepeatInterval.daily,
      androidScheduleMode: AndroidScheduleMode.inexact,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'draft_reminders',
          'Draft reminders',
          channelDescription:
              'Optional local reminders to continue a CV draft.',
          importance: Importance.low,
          priority: Priority.low,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  @override
  Future<void> cancelDraftReminder() async {
    if (!_supportsNotifications) {
      return;
    }
    await _ensureInitialized();
    await _plugin.cancel(id: 8201);
  }

  bool get _supportsNotifications =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
}
