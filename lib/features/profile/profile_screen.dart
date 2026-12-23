import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({this.onOpenCollections, super.key});

  final VoidCallback? onOpenCollections;

  @override
  Widget build(BuildContext context) {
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
              onItemTap: (label) => _onSettingTap(context, label),
              items: [
                _SettingItem(Icons.person_outline, 'Personal info'),
                _SettingItem(Icons.folder_copy_outlined, 'My Collections'),
              ],
            ),
            const SizedBox(height: 20),
            _SettingsGroup(
              title: 'Preferences',
              onItemTap: (label) => _onSettingTap(context, label),
              items: [
                _SettingItem(Icons.language_outlined, 'Language'),
                _SettingItem(Icons.notifications_none, 'Notifications'),
              ],
            ),
            const SizedBox(height: 20),
            _SettingsGroup(
              title: 'Support',
              onItemTap: (label) => _onSettingTap(context, label),
              items: [
                _SettingItem(Icons.help_outline, 'Help'),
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

  void _onSettingTap(BuildContext context, String label) {
    if (label == 'My Collections' && onOpenCollections != null) {
      onOpenCollections!();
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
        'Skill Studio currently uses English throughout the app.',
      ),
      'Notifications' => (
        'Notifications',
        'Skill Studio does not send notifications or use background tracking.',
      ),
      'Help' => (
        'Help',
        'Create a CV from Home, complete its details, choose a template, then export a PDF or Word file.',
      ),
      'Rate the app' => (
        'Thank you',
        'Thanks for using Skill Studio. Your feedback helps improve the app.',
      ),
      'Privacy policy' => (
        'Privacy policy',
        'Your CV information is stored locally on this device. Skill Studio does not require an account, send your resume to a server, or use paid AI services. Exported files are shared only when you choose to share or save them.',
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
