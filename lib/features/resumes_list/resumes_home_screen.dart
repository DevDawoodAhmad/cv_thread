import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../editor/user_details_editor_screen.dart';
import '../import_export/import_resume_screen.dart';
import '../templates/template_catalog.dart';
import '../templates/widgets/template_gallery_picker.dart';
import 'presentation/resumes_providers.dart';

class ResumesHomeScreen extends ConsumerStatefulWidget {
  final Key? createKey;
  final Key? importKey;

  const ResumesHomeScreen({
    this.onOpenProfile,
    this.onOpenTools,
    this.createKey,
    this.importKey,
    super.key,
  });

  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenTools;

  @override
  ConsumerState<ResumesHomeScreen> createState() => _ResumesHomeScreenState();
}

class _ResumesHomeScreenState extends ConsumerState<ResumesHomeScreen> {
  final TextEditingController _titleController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resumes = ref.watch(resumesListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.horizontalScreenInset,
            12,
            AppTheme.horizontalScreenInset,
            100,
          ),
          children: [
            _HomeHeader(onOpenProfile: widget.onOpenProfile),
            const SizedBox(height: 22),
            KeyedSubtree(
              key: widget.createKey,
              child: _CreateHeroCard(onCreate: _createResume),
            ),
            const SizedBox(height: 12),
            KeyedSubtree(
              key: widget.importKey,
              child: OutlinedButton.icon(
                key: const ValueKey('import_resume_action'),
                onPressed: _importResume,
                icon: const Icon(Icons.file_upload_outlined),
                label: const Text('Import a resume'),
              ),
            ),
            const SizedBox(height: 24),
            _SectionHeading(
              title: 'Smart tools',
              actionLabel: 'See all',
              onAction: widget.onOpenTools,
            ),
            const SizedBox(height: 12),
            _SmartToolsRow(onOpenTools: widget.onOpenTools),
            const SizedBox(height: 26),
            _SectionHeading(
              title: 'My Collections',
              actionLabel: null,
              onAction: null,
            ),
            const SizedBox(height: 12),
            resumes.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(99)),
                  child: LinearProgressIndicator(
                    key: ValueKey('resume_list_loading'),
                    minHeight: 3,
                    color: AppColors.primary,
                    backgroundColor: AppColors.raisedSurface,
                  ),
                ),
              ),
              error: (error, stackTrace) => _LoadError(
                message: error.toString(),
                onRetry: () => ref.read(resumesListProvider.notifier).reload(),
              ),
              data: (items) => items.isEmpty
                  ? _EmptyState(onCreate: _createResume)
                  : _ResumeList(
                resumes: items,
                onTap: _openEditor,
                onRename: _renameResume,
                onDuplicate: _duplicateResume,
                onDelete: _confirmDelete,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _showTitleDialog({
    required String heading,
    required String actionLabel,
    String initialValue = '',
  }) async {
    _titleController.text = initialValue;
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(heading),
        content: TextField(
          controller: _titleController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Resume title'),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.of(dialogContext).pop(value.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final title = _titleController.text.trim();
              if (title.isNotEmpty) {
                Navigator.of(dialogContext).pop(title);
              }
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  /// Stops repeated taps from starting a second create while one is running.
  bool _creating = false;

  Future<void> _createResume() async {
    if (_creating) return;
    _creating = true;
    try {
      await _runCreateResume();
    } finally {
      _creating = false;
    }
  }

  Future<void> _runCreateResume() async {
    final title = await _showTitleDialog(
      heading: 'Create a resume',
      actionLabel: 'Create',
    );
    if (title == null || !mounted) {
      return;
    }
    final templateId = await showTemplateGalleryPicker(context);
    if (templateId == null || !mounted) {
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    final Resume? resume;
    try {
      resume = await ref
          .read(resumesListProvider.notifier)
          .createResumeAndReturn(title, templateId: templateId);
    } finally {
      navigator.pop();
    }
    if (!mounted) {
      return;
    }
    if (resume == null) {
      final error = ref.read(resumesListProvider).error;
      _showSnackbar(
        error == null
            ? 'Could not create resume.'
            : 'Could not create resume: $error',
      );
      return;
    }
    await _openEditor(resume);
  }

  Future<void> _importResume() async {
    final imported = await Navigator.of(context).push<Resume>(
      MaterialPageRoute<Resume>(builder: (_) => const ImportResumeScreen()),
    );
    if (imported != null && mounted) {
      await _openEditor(imported);
    }
  }

  Future<void> _renameResume(Resume resume) async {
    final title = await _showTitleDialog(
      heading: 'Rename resume',
      actionLabel: 'Save',
      initialValue: resume.title,
    );
    if (title == null || !mounted || resume.id == null) {
      return;
    }
    await ref
        .read(resumesListProvider.notifier)
        .renameResume(resume.id!, title);
  }

  Future<void> _duplicateResume(Resume resume) async {
    if (resume.id == null) {
      return;
    }
    await ref.read(resumesListProvider.notifier).duplicateResume(resume.id!);
  }

  Future<void> _confirmDelete(Resume resume) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete resume?'),
        content: Text('“${resume.title}” and its contents will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted || resume.id == null) {
      return;
    }
    await ref.read(resumesListProvider.notifier).deleteResume(resume.id!);
    if (!mounted || ref.read(resumesListProvider).hasError) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Resume deleted')));
  }

  Future<void> _openEditor(Resume resume) async {
    final resumeId = resume.id;
    if (resumeId == null) {
      _showSnackbar('This resume cannot be opened until it is saved.');
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => UserDetailsEditorScreen(resumeId: resumeId),
      ),
    );
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good evening',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ready to shape your next opportunity?',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Profile',
          onPressed: onOpenProfile,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.raisedSurface,
            foregroundColor: AppColors.primary,
            fixedSize: const Size(48, 48),
          ),
          icon: const Icon(Icons.person_outline_rounded),
        ),
      ],
    );
  }
}

class _CreateHeroCard extends StatelessWidget {
  const _CreateHeroCard({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.teal,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onCreate,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create a new CV',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Start with a few details. We’ll take it from there.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.background,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class _SmartToolsRow extends StatelessWidget {
  const _SmartToolsRow({required this.onOpenTools});

  final VoidCallback? onOpenTools;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _SmartToolCard(
              key: const ValueKey('home_smart_phrase_card'),
              icon: Icons.format_quote_rounded,
              label: 'Smart Phrase Bank',
              onTap: onOpenTools,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _SmartToolCard(
              key: const ValueKey('home_ats_checker_card'),
              icon: Icons.fact_check_outlined,
              label: 'Cover Letter / ATS Checker',
              onTap: onOpenTools,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartToolCard extends StatelessWidget {
  const _SmartToolCard({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.raisedSurface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0x33FF7A66),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppColors.aiAccent, size: 21),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.description_outlined,
                color: AppColors.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No resumes yet',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start with a blank resume. Your work is saved on this device.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.secondaryText,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add),
                label: const Text('Create Resume'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResumeList extends StatelessWidget {
  const _ResumeList({
    required this.resumes,
    required this.onTap,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
  });

  final List<Resume> resumes;
  final ValueChanged<Resume> onTap;
  final ValueChanged<Resume> onRename;
  final ValueChanged<Resume> onDuplicate;
  final ValueChanged<Resume> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(top: 16, bottom: 96),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: resumes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final resume = resumes[index];
        return Card(
          color: AppColors.raisedSurface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            onTap: () => onTap(resume),
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.rowPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _MiniResumeThumbnail(
                        accentColor: _parseAccentColor(resume.accentColor),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              resume.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                color: AppColors.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _TemplateTag(templateId: resume.templateId),
                            const SizedBox(height: 6),
                            Text(
                              _formatUpdatedAt(resume.updatedAt),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.secondaryText),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<_ResumeAction>(
                        tooltip: 'Resume actions',
                        icon: const Icon(
                          Icons.more_vert,
                          color: AppColors.secondaryText,
                        ),
                        onSelected: (action) {
                          switch (action) {
                            case _ResumeAction.rename:
                              onRename(resume);
                            case _ResumeAction.duplicate:
                              onDuplicate(resume);
                            case _ResumeAction.delete:
                              onDelete(resume);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: _ResumeAction.rename,
                            child: Text('Rename'),
                          ),
                          PopupMenuItem(
                            value: _ResumeAction.duplicate,
                            child: Text('Duplicate'),
                          ),
                          PopupMenuItem(
                            value: _ResumeAction.delete,
                            child: Text('Delete'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: 0.68,
                      minHeight: 4,
                      color: AppColors.primary,
                      backgroundColor: AppColors.surface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniResumeThumbnail extends StatelessWidget {
  const _MiniResumeThumbnail({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 58,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: AppColors.resumePage,
        borderRadius: BorderRadius.circular(5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 4,
            width: 20,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 5),
          for (var index = 0; index < 4; index++) ...[
            Container(
              height: 2,
              width: index.isEven ? 28 : 23,
              color: const Color(0xFFB8BEBD),
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}

class _TemplateTag extends StatelessWidget {
  const _TemplateTag({required this.templateId});

  final String templateId;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          cvTemplateOptionForId(templateId)?.label ??
              templateId.replaceAll('_', ' '),
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppColors.secondaryText),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppColors.aiAccent, size: 36),
          const SizedBox(height: 12),
          Text(
            'Could not load resumes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

enum _ResumeAction { rename, duplicate, delete }

Color _parseAccentColor(String value) {
  final hex = value.startsWith('#') ? value.substring(1) : value;
  if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(hex)) {
    return AppColors.primary;
  }
  return Color(int.parse('FF$hex', radix: 16));
}

String _formatUpdatedAt(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) {
    return 'Updated $value';
  }
  final local = date.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour < 12 ? 'AM' : 'PM';
  return 'Updated ${months[local.month - 1]} ${local.day}, '
      '${local.year} at $hour:$minute $period';
}
