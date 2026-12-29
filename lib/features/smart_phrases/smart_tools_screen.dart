import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../export/cover_letter_builder_screen.dart';
import '../invoice/invoice_list_screen.dart';
import 'ats_checker_screen.dart';
import 'smart_phrase_bank_sheet.dart';

class SmartToolsScreen extends StatelessWidget {
  const SmartToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
          children: [
            Text(
              'Smart Tools',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Practical guidance to help with your applications and work.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 24),
            _ToolCard(
              icon: Icons.format_quote_rounded,
              title: 'Smart Phrase Bank',
              description:
              'Find strong, role-focused action phrases for your experience.',
              onTap: () => SmartPhraseBankSheet.show(
                context,
                onPhraseSelected: (phrase) async {
                  await Clipboard.setData(ClipboardData(text: phrase.content));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Phrase copied. Open an Experience entry to add it.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            _ToolCard(
              key: const ValueKey('cover_letter_builder_tool'),
              icon: Icons.mail_outline_rounded,
              title: 'Cover Letter Builder',
              description:
              'Create a tailored letter and export a PDF entirely offline.',
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (context) => const CoverLetterBuilderScreen(),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _ToolCard(
              icon: Icons.fact_check_outlined,
              title: 'ATS Checker',
              description:
              'Run an offline checklist for common ATS-friendly details.',
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (context) => const AtsCheckerScreen(),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _ToolCard(
              key: const ValueKey('invoice_tool'),
              icon: Icons.receipt_long_outlined,
              title: 'Invoice Maker',
              description: 'Bill clients, track payments and export a PDF.',
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (context) => const InvoiceListScreen(),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.offline_bolt_outlined, color: AppColors.aiAccent),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Works fully offline. Your CV stays on this device.',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        height: 1.45,
                      ),
                    ),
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

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.title,
    required this.description,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 3,
      shadowColor: const Color(0x557A3E1D),
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0x1FC2410C),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: AppColors.aiAccent, size: 25),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.secondaryText,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.secondaryText,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}