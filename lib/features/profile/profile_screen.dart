import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
            const _SettingsGroup(
              title: 'Your account',
              items: [
                _SettingItem(Icons.person_outline, 'Personal info'),
                _SettingItem(Icons.folder_copy_outlined, 'My Collections'),
              ],
            ),
            const SizedBox(height: 20),
            const _SettingsGroup(
              title: 'Preferences',
              items: [
                _SettingItem(Icons.language_outlined, 'Language'),
                _SettingItem(Icons.notifications_none, 'Notifications'),
              ],
            ),
            const SizedBox(height: 20),
            const _SettingsGroup(
              title: 'Support',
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
  const _SettingsGroup({required this.title, required this.items});

  final String title;
  final List<_SettingItem> items;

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
                _SettingsRow(item: items[index]),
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
  const _SettingsRow({required this.item});

  final _SettingItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
    );
  }
}

class _SettingItem {
  const _SettingItem(this.icon, this.label);

  final IconData icon;
  final String label;
}
