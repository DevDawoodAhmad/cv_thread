import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../notifications/notification_preferences.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({this.onOpenCollections, super.key});

  final VoidCallback? onOpenCollections;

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
              'Profile',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            const _ProfileHeader(),
            const SizedBox(height: 24),
            _SettingsGroup(
              title: 'Your account',
              onItemTap: (label) => _onSettingTap(context, ref, label),
              items: [
                _SettingItem(Icons.person_outline, 'Personal info'),
                _SettingItem(Icons.folder_copy_outlined, 'My Collections'),
              ],
            ),
            const SizedBox(height: 20),
            _SettingsGroup(
              title: 'Preferences',
              onItemTap: (label) => _onSettingTap(context, ref, label),
              items: [
                _SettingItem(Icons.language_outlined, 'Language'),
                _SettingItem(Icons.notifications_none, 'Notifications'),
              ],
            ),
            const SizedBox(height: 20),
            _SettingsGroup(
              title: 'Support',
              onItemTap: (label) => _onSettingTap(context, ref, label),
              items: [
                _SettingItem(Icons.help_outline, 'Help'),
                _SettingItem(Icons.email_outlined, 'Contact support'),
                _SettingItem(Icons.star_border_rounded, 'Rate the app'),
                _SettingItem(Icons.privacy_tip_outlined, 'Privacy policy'),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Local-only mode (offline)',
                    style: TextStyle(color: AppColors.primaryText),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSettingTap(BuildContext context, WidgetRef ref, String label) {
    if (label == 'My Collections' && onOpenCollections != null) {
      onOpenCollections!();
      return;
    }
    if (label == 'Notifications') {
      _showNotificationSettings(context);
      return;
    }
    if (label == 'Privacy policy') {
      _showPrivacyPolicy(context);
      return;
    }
    if (label == 'Rate the app') {
      _rateTheApp(context);
      return;
    }
    if (label == 'Contact support') {
      _contactSupport(context);
      return;
    }
    final (title, message) = switch (label) {
      'Personal info' => (
        'Personal info',
        'Add or update your contact details from the Personal step of a CV.',
      ),
      'My Collections' => (
        'My Collections',
        'Your saved CVs are available on the Home tab.',
      ),
      'Language' => (
        'Language',
        '${AppConfig.appName} currently uses English throughout the app.',
      ),
      'Help' => (
        'Help',
        'Create a CV, choose a template before entering details, add optional role suggestions, then review and export a PDF or Word file. Contact ${AppConfig.supportEmail} for help.',
      ),
      _ => (label, 'This setting is not available.'),
    };
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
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

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.raisedSurface,
          child: Icon(Icons.person_outline, color: AppColors.primary, size: 28),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your profile',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Your CV data stays on this device.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.secondaryText),
            ),
          ],
        ),
      ],
    );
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
        Container(
          decoration: BoxDecoration(
            color: AppColors.raisedSurface,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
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
            Icon(item.icon, color: AppColors.secondaryText, size: 21),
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
