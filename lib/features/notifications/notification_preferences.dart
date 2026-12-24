import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/daos/app_preferences_dao.dart';
import 'local_notification_gateway.dart';
import '../resumes_list/presentation/resumes_providers.dart';

const notificationsEnabledKey = 'notifications_enabled';
const draftRemindersEnabledKey = 'draft_reminders_enabled';

final localNotificationGatewayProvider = Provider<LocalNotificationGateway>((
  ref,
) {
  return FlutterLocalNotificationGateway();
});

final notificationPreferencesProvider =
    AsyncNotifierProvider<
      NotificationPreferencesNotifier,
      NotificationPreferences
    >(NotificationPreferencesNotifier.new);

class NotificationPreferences {
  const NotificationPreferences({
    required this.enabled,
    required this.draftRemindersEnabled,
  });

  final bool enabled;
  final bool draftRemindersEnabled;

  NotificationPreferences copyWith({
    bool? enabled,
    bool? draftRemindersEnabled,
  }) {
    return NotificationPreferences(
      enabled: enabled ?? this.enabled,
      draftRemindersEnabled:
          draftRemindersEnabled ?? this.draftRemindersEnabled,
    );
  }
}

class NotificationPreferencesNotifier
    extends AsyncNotifier<NotificationPreferences> {
  AppPreferencesDao? _dao;

  @override
  Future<NotificationPreferences> build() async {
    final database = await ref.watch(appDatabaseProvider).database;
    _dao = AppPreferencesDao(database);
    return NotificationPreferences(
      enabled: await _dao!.getBool(notificationsEnabledKey),
      draftRemindersEnabled: await _dao!.getBool(draftRemindersEnabledKey),
    );
  }

  Future<void> setEnabled(bool enabled) async {
    final dao = _requireDao();
    await dao.setBool(notificationsEnabledKey, enabled);
    if (!enabled) {
      await dao.setBool(draftRemindersEnabledKey, false);
    }
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          enabled: enabled,
          draftRemindersEnabled: enabled
              ? current.draftRemindersEnabled
              : false,
        ),
      );
    }
  }

  Future<void> setDraftRemindersEnabled(bool enabled) async {
    final current = state.asData?.value;
    if (current == null || !current.enabled) {
      throw StateError('Enable notifications before scheduling reminders.');
    }
    await _requireDao().setBool(draftRemindersEnabledKey, enabled);
    state = AsyncData(current.copyWith(draftRemindersEnabled: enabled));
  }

  AppPreferencesDao _requireDao() {
    final dao = _dao;
    if (dao == null) {
      throw StateError('Notification preferences are not loaded.');
    }
    return dao;
  }
}
