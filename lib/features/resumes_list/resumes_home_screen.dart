import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import 'presentation/resumes_providers.dart';

class ResumesHomeScreen extends ConsumerStatefulWidget {
  const ResumesHomeScreen({super.key});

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
      appBar: AppBar(
        title: const Text('My Resumes'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.horizontalScreenInset,
        ),
        child: resumes.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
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
      ),
      floatingActionButton: resumes.maybeWhen(
        data: (items) => items.isEmpty
            ? null
            : FloatingActionButton.extended(
                onPressed: _createResume,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                icon: const Icon(Icons.add),
                label: const Text('Create Resume'),
              ),
        orElse: () => null,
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

  Future<void> _createResume() async {
    final title = await _showTitleDialog(
      heading: 'Create a resume',
      actionLabel: 'Create',
    );
    if (title == null || !mounted) {
      return;
    }
    await ref.read(resumesListProvider.notifier).createResume(title);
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
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _EditorPlaceholderScreen(title: resume.title),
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
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _parseAccentColor(resume.accentColor),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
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
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _TemplateTag(templateId: resume.templateId),
                            Text(
                              _formatUpdatedAt(resume.updatedAt),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.secondaryText),
                            ),
                          ],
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
            ),
          ),
        );
      },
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
          templateId,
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

class _EditorPlaceholderScreen extends StatelessWidget {
  const _EditorPlaceholderScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editor')),
      body: Center(
        child: Text(
          'Editor for $title will be added in a later slice.',
          textAlign: TextAlign.center,
        ),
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
