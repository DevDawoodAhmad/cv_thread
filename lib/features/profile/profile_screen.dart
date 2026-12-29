import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/jewel_icon.dart';
import '../../core/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../notifications/notification_preferences.dart';
import '../tour/app_tour.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          key: const ValueKey('profile_settings_list'),
          padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
          children: [
            Text(
              'Settings',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            _SettingsGroup(
              title: 'Preferences',
              onItemTap: (label) => _onSettingTap(context, label),
              items: const [
                _SettingItem(Icons.notifications_none, 'Notifications'),
              ],
            ),
            const SizedBox(height: 20),
            _SettingsGroup(
              title: 'Support',
              onItemTap: (label) => _onSettingTap(context, label),
              items: const [
                _SettingItem(Icons.explore_outlined, 'App tour'),
                _SettingItem(Icons.email_outlined, 'Contact support'),
                _SettingItem(Icons.star_border_rounded, 'Rate the app'),
                _SettingItem(Icons.privacy_tip_outlined, 'Privacy policy'),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Local-only mode (offline)',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText),
            ),
          ],
        ),
      ),
    );
  }

  void _onSettingTap(BuildContext context, String label) {
    switch (label) {
      case 'Notifications':
        _showNotificationSettings(context);
      case 'App tour':
        tourReplayRequests.value++;
      case 'Contact support':
        _contactSupport(context);
      case 'Rate the app':
        _rateTheApp(context);
      case 'Privacy policy':
        _showPrivacyPolicy(context);
    }
  }

  void _showNotificationSettings(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Notifications'),
        content: Consumer(
          builder: (context, ref, _) {
            final preferences = ref.watch(notificationPreferencesProvider);
            return preferences.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
              error: (error, stackTrace) => Text(
                'Could not load notification preferences: $error',
                style: const TextStyle(color: AppColors.secondaryText),
              ),
              data: (settings) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    key: const ValueKey('notifications_preference'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Allow local notifications'),
                    subtitle: const Text(
                      'Only local export updates and reminders. No push service.',
                    ),
                    value: settings.enabled,
                    onChanged: (value) =>
                        _setNotifications(context, ref, value),
                  ),
                  SwitchListTile(
                    key: const ValueKey('draft_reminders_preference'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Daily draft reminder'),
                    subtitle: const Text('Optional and stored on this device.'),
                    value: settings.draftRemindersEnabled,
                    onChanged: settings.enabled
                        ? (value) => _setDraftReminder(context, ref, value)
                        : null,
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _setNotifications(
      BuildContext context,
      WidgetRef ref,
      bool enabled,
      ) async {
    try {
      final gateway = ref.read(localNotificationGatewayProvider);
      final permissionGranted = !enabled || await gateway.requestPermission();
      if (!context.mounted) {
        return;
      }
      if (!permissionGranted) {
        _showMessage(context, 'Notification permission was not granted.');
        return;
      }
      if (!enabled) {
        await gateway.cancelDraftReminder();
      }
      await ref
          .read(notificationPreferencesProvider.notifier)
          .setEnabled(enabled);
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not update notifications: $error');
      }
    }
  }

  Future<void> _setDraftReminder(
      BuildContext context,
      WidgetRef ref,
      bool enabled,
      ) async {
    try {
      final gateway = ref.read(localNotificationGatewayProvider);
      if (enabled) {
        await gateway.scheduleDraftReminder();
      } else {
        await gateway.cancelDraftReminder();
      }
      await ref
          .read(notificationPreferencesProvider.notifier)
          .setDraftRemindersEnabled(enabled);
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not update the draft reminder: $error');
      }
    }
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Privacy policy'),
        content: SelectableText(
          'Your CV remains on this device unless you choose to share an export.\n\n'
              '${AppConfig.privacyPolicyUrl}',
        ),
        actions: [
          TextButton(
            key: const ValueKey('copy_privacy_policy'),
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: AppConfig.privacyPolicyUrl),
              );
              if (!dialogContext.mounted || !context.mounted) {
                return;
              }
              Navigator.of(dialogContext).pop();
              _showMessage(context, 'Privacy policy link copied.');
            },
            child: const Text('Copy link'),
          ),
          TextButton(
            key: const ValueKey('open_privacy_policy'),
            onPressed: () async {
              final opened = await _launchExternal(
                Uri.parse(AppConfig.privacyPolicyUrl),
              );
              if (!opened) {
                await Clipboard.setData(
                  const ClipboardData(text: AppConfig.privacyPolicyUrl),
                );
              }
              if (!dialogContext.mounted || !context.mounted) {
                return;
              }
              Navigator.of(dialogContext).pop();
              _showMessage(
                context,
                opened
                    ? 'Opening privacy policy.'
                    : 'Could not open the link; it has been copied.',
              );
            },
            child: const Text('Open policy'),
          ),
        ],
      ),
    );
  }

  Future<void> _rateTheApp(BuildContext context) async {
    final uri = AppConfig.playStoreRatingUri;
    if (uri == null) {
      _showMessage(context, 'The app store listing is not configured yet.');
      return;
    }
    final opened = await _launchExternal(uri);
    if (!context.mounted) {
      return;
    }
    _showMessage(
      context,
      opened ? 'Opening the app store.' : 'Could not open the app store link.',
    );
  }

  Future<void> _contactSupport(BuildContext context) async {
    final uri = Uri(scheme: 'mailto', path: AppConfig.supportEmail);
    final opened = await _launchExternal(uri);
    if (!opened) {
      await Clipboard.setData(
        const ClipboardData(text: AppConfig.supportEmail),
      );
    }
    if (!context.mounted) {
      return;
    }
    _showMessage(
      context,
      opened
          ? 'Opening email to ${AppConfig.supportEmail}.'
          : 'Could not open email; the address has been copied.',
    );
  }

  Future<bool> _launchExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.items,
    required this.onItemTap,
  });

  final String title;
  final List<_SettingItem> items;
  final ValueChanged<String> onItemTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: AppColors.secondaryText),
          ),
        ),
        Material(
          color: AppColors.surface,
          elevation: 3,
          shadowColor: const Color(0x557A3E1D),
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                _SettingsRow(
                  item: items[index],
                  onTap: () => onItemTap(items[index].label),
                ),
                if (index < items.length - 1)
                  const Divider(height: 1, indent: 54, endIndent: 16),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.item, required this.onTap});

  final _SettingItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.rowPadding,
          vertical: 14,
        ),
        child: Row(
          children: [
            JewelIcon(item.icon, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.label,
                style: const TextStyle(color: AppColors.primaryText),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingItem {
  const _SettingItem(this.icon, this.label);

  final IconData icon;
  final String label;
}