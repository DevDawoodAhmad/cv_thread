import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../editor/presentation/editor_providers.dart';
import '../preview/resume_preview_screen.dart';
import 'template_catalog.dart';
import 'widgets/template_miniature.dart';

class TemplateSelectionScreen extends ConsumerStatefulWidget {
  const TemplateSelectionScreen({required this.resumeId, super.key});

  final int resumeId;

  @override
  ConsumerState<TemplateSelectionScreen> createState() =>
      _TemplateSelectionScreenState();
}

class _TemplateSelectionScreenState
    extends ConsumerState<TemplateSelectionScreen> {
  String _activeFilter = 'All';
  String? _selectedTemplateId;
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(resumeEditorProvider(widget.resumeId));
    final savedTemplateId = editor.asData?.value.resume.templateId;
    final selectedTemplateId =
        _selectedTemplateId ??
        (cvTemplateOptions.any((template) => template.id == savedTemplateId)
            ? savedTemplateId!
            : 'modern');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Choose your look'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: editor.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => _TemplateError(
          error: error,
          onRetry: () =>
              ref.read(resumeEditorProvider(widget.resumeId).notifier).reload(),
        ),
        data: (data) {
          final templates = cvTemplateOptions
              .where(
                (template) =>
                    _activeFilter == 'All' ||
                    template.category == _activeFilter,
              )
              .toList(growable: false);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      for (final filter in templateFilterCategories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: ValueKey('template-filter-$filter'),
                            label: Text(filter),
                            selected: _activeFilter == filter,
                            onSelected: (_) =>
                                setState(() => _activeFilter = filter),
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.raisedSurface,
                            labelStyle: TextStyle(
                              color: _activeFilter == filter
                                  ? AppColors.background
                                  : AppColors.secondaryText,
                            ),
                            side: BorderSide.none,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'A4 page size · Recommended',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  key: const ValueKey('template_grid'),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: templates.length,
                  itemBuilder: (context, index) {
                    final template = templates[index];
                    final isSelected = selectedTemplateId == template.id;
                    return _TemplateOptionCard(
                      key: ValueKey('template-card-${template.id}'),
                      templateId: template.id,
                      label: template.label,
                      selected: isSelected,
                      accentColor: _parseAccentColor(data.resume.accentColor),
                      onTap: () =>
                          setState(() => _selectedTemplateId = template.id),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: editor.asData == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('use_template_button'),
                    onPressed: _isSaving
                        ? null
                        : () => _useTemplate(selectedTemplateId),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.background,
                            ),
                          )
                        : const Text('Use this template'),
                  ),
                ),
              ),
            ),
    );
  }

  Future<void> _useTemplate(String templateId) async {
    setState(() => _isSaving = true);
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .updateResumeStyle(templateId: templateId);
      if (mounted) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (context) =>
                ResumePreviewScreen(resumeId: widget.resumeId),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save template: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

class _TemplateOptionCard extends StatelessWidget {
  const _TemplateOptionCard({
    super.key,
    required this.templateId,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String templateId;
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.topRight,
                  children: [
                    Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: TemplateMiniature(
                          templateId: templateId,
                          accentColor: accentColor,
                          width: 106,
                          height: 138,
                        ),
                      ),
                    ),
                    if (selected)
                      const CircleAvatar(
                        radius: 12,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.check,
                          color: AppColors.background,
                          size: 16,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.primary,
                      size: 18,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplateError extends StatelessWidget {
  const _TemplateError({required this.error, required this.onRetry});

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
              'Could not load template options: $error',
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

Color _parseAccentColor(String value) {
  final hex = value.startsWith('#') ? value.substring(1) : value;
  if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(hex)) {
    return AppColors.primary;
  }
  return Color(int.parse('FF$hex', radix: 16));
}
