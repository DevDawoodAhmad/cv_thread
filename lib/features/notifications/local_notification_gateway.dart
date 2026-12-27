import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../export/services/device_file_saver.dart';

Future<void> _openFromPayload(String? payload) async {
  if (payload == null) return;
  try {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    await DeviceFileSaver.open(data['uri'] as String, data['mime'] as String);
  } catch (error) {
    debugPrint('Could not open the exported file: $error');
  }
}

abstract interface class LocalNotificationGateway {
  Future<bool> requestPermission();

  Future<void> showExportCompleted(
      String format, {
        String? uri,
        String? mimeType,
      });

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
      onDidReceiveNotificationResponse: (response) =>
          _openFromPayload(response.payload),
    )
        .then((_) {});
  }

  /// Opens the file when a tapped notification started the app.
  Future<void> openFromLaunch() async {
    if (!_supportsNotifications) return;
    try {
      await _ensureInitialized();
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp == true) {
        await _openFromPayload(details?.notificationResponse?.payload);
      }
    } catch (error) {
      debugPrint('Could not read the launch notification: $error');
    }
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
  Future<void> showExportCompleted(
      String format, {
        String? uri,
        String? mimeType,
      }) async {
    if (!_supportsNotifications) {
      return;
    }
    await _ensureInitialized();
    await _plugin.show(
      id: 8200,
      title: 'Export ready',
      body: uri == null
          ? 'Your $format export is ready to share or save.'
          : 'Tap to open your saved $format file.',
      payload: uri == null ? null : jsonEncode({'uri': uri, 'mime': mimeType}),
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
