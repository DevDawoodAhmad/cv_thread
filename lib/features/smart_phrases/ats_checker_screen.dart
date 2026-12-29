import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../editor/presentation/editor_providers.dart';
import '../editor/user_details_editor_screen.dart';
import '../resumes_list/presentation/resumes_providers.dart';
import 'services/ats_checker.dart';

class AtsCheckerScreen extends ConsumerStatefulWidget {
  const AtsCheckerScreen({this.initialResumeId, super.key});

  final int? initialResumeId;

  @override
  ConsumerState<AtsCheckerScreen> createState() => _AtsCheckerScreenState();
}

class _AtsCheckerScreenState extends ConsumerState<AtsCheckerScreen> {
  int? _selectedResumeId;
  final _checker = const AtsChecker();

  @override
  Widget build(BuildContext context) {
    final resumes = ref.watch(resumesListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('ATS Checklist'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: resumes.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => _AtsError(
          error: error,
          onRetry: () => ref.read(resumesListProvider.notifier).reload(),
        ),
        data: (savedResumes) => _buildResumeReport(savedResumes),
      ),
    );
  }

  Widget _buildResumeReport(List<Resume> savedResumes) {
    final available = savedResumes
        .where((resume) => resume.id != null)
        .toList();
    if (available.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.description_outlined,
                size: 44,
                color: AppColors.secondaryText,
              ),
              const SizedBox(height: 12),
              Text(
                'Create a CV to run the offline ATS checklist.',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: AppColors.primaryText),
              ),
            ],
          ),
        ),
      );
    }

    final requestedId = _selectedResumeId ?? widget.initialResumeId;
    final selected = available.where((resume) => resume.id == requestedId);
    final resume = selected.isNotEmpty ? selected.first : available.first;
    final resumeId = resume.id!;
    final editor = ref.watch(resumeEditorProvider(resumeId));

    return ListView(
      padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
      children: [
        Text(
          'Choose a saved CV',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: AppTheme.softShadow,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
          child: DropdownButton<int>(
            key: const ValueKey('ats_resume_selector'),
            value: resumeId,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            dropdownColor: AppColors.surface,
            style: const TextStyle(color: AppColors.primaryText),
            items: [
              for (final item in available)
                DropdownMenuItem(
                  value: item.id,
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              if (id != null) {
                setState(() => _selectedResumeId = id);
              }
            },
          ),
        ),
        const SizedBox(height: 20),
        editor.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (error, stackTrace) => _AtsEditorError(
            error: error,
            onRetry: () =>
                ref.read(resumeEditorProvider(resumeId).notifier).reload(),
          ),
          data: (data) => _buildChecks(_checker.evaluate(data), resumeId),
        ),
      ],
    );
  }

  Widget _buildChecks(AtsReport report, int resumeId) {
    final scoreColor = report.score >= 75
        ? AppColors.primary
        : report.score >= 50
        ? const Color(0xFFFFC857)
        : AppColors.aiAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
          child: Row(
            children: [
              Container(
                width: 82,
                height: 82,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: scoreColor, width: 5),
                ),
                child: Text(
                  '${report.score}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: scoreColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ATS readiness',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Offline checklist score out of ${report.maximumScore}.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (report.warnings.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0x1FC2410C),
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            ),
            child: Text(
              report.warnings.map((warning) => '• $warning').join('\n'),
              style: const TextStyle(color: AppColors.primaryText, height: 1.5),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          'Checklist',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        for (final check in report.checks) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              boxShadow: AppTheme.softShadow,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  check.passed
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  color: check.passed ? AppColors.primary : AppColors.aiAccent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              check.title,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                color: AppColors.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${check.points}/${check.maximumPoints}',
                            style: TextStyle(
                              color: check.passed
                                  ? AppColors.primary
                                  : AppColors.secondaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        check.passed ? check.detail : check.suggestion,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                          height: 1.4,
                        ),
                      ),
                      if (!check.passed)
                        TextButton.icon(
                          key: ValueKey(
                            'ats_fix_${check.sectionType}_${check.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}',
                          ),
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (context) => UserDetailsEditorScreen(
                                resumeId: resumeId,
                                returnOnSave: true,
                                initialStep: _editorStepForSection(
                                  check.sectionType,
                                ),
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: Text('Fix in ${check.sectionType}'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'This offline checklist gives general formatting and content guidance; it does not guarantee a hiring outcome.',
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  int _editorStepForSection(String sectionType) =>
      switch (sectionType.toLowerCase()) {
        'education' => 1,
        'experience' => 2,
        'skills' => 3,
        'extras' => 4,
        _ => 0,
      };
}

class _AtsError extends StatelessWidget {
  const _AtsError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Could not load saved CVs: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _AtsEditorError extends StatelessWidget {
  const _AtsEditorError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            'Could not load this CV: $error',
            style: const TextStyle(color: AppColors.secondaryText),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}