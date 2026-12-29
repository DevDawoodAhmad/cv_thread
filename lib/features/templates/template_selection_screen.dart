import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../editor/presentation/editor_providers.dart';
import '../preview/resume_preview_screen.dart';
import 'template_catalog.dart';
import 'widgets/template_coverflow.dart';

class TemplateSelectionScreen extends ConsumerStatefulWidget {
  const TemplateSelectionScreen({required this.resumeId, super.key});

  final int resumeId;

  @override
  ConsumerState<TemplateSelectionScreen> createState() =>
      _TemplateSelectionScreenState();
}

class _TemplateSelectionScreenState
    extends ConsumerState<TemplateSelectionScreen> {
  String? _selectedTemplateId;
  bool _isSaving = false;

  Color _templateAccent(CvTemplateOption template) => switch (template.id) {
    'modern' => AppColors.templateBlue,
    'minimal' => AppColors.templateIndigo,
    'classic' => AppColors.templateAmber,
    'executive' => AppColors.templateEmerald,
    'split_sidebar' => AppColors.templatePlum,
    _ => AppColors.templateCoral,
  };

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(resumeEditorProvider(widget.resumeId));
    final saved = editor.asData?.value.resume.templateId ?? '';
    final selectedId = _selectedTemplateId ??
        (cvTemplateOptionForId(saved) != null
            ? cvTemplateLayoutId(saved)
            : 'modern');

    return Scaffold(
      appBar: AppBar(title: const Text('Choose a template'), centerTitle: true),
      body: editor.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _TemplateError(
          error: error,
          onRetry: () =>
              ref.read(resumeEditorProvider(widget.resumeId).notifier).reload(),
        ),
        data: (data) {
          final templates = [
            ...cvPickerTemplates.where((t) => t.id.startsWith('studio_')),
            ...cvPickerTemplates.where((t) => !t.id.startsWith('studio_')),
          ];
          final found = templates.indexWhere((t) => t.id == selectedId);
          final index = found < 0 ? 0 : found;
          final current = templates[index];

          return SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: TemplateCoverflow(
                    key: const ValueKey('template_swipe_carousel'),
                    templates: templates,
                    initialIndex: index,
                    accentFor: _templateAccent,
                    onChanged: (i) =>
                        setState(() => _selectedTemplateId = templates[i].id),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: FilledButton(
                    key: const ValueKey('use_template_button'),
                    onPressed:
                    _isSaving ? null : () => _useTemplate(current.id),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _isSaving
                          ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Text('Use this template'),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _hexFor(Color color) =>
      '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  Future<void> _useTemplate(String templateId) async {
    setState(() => _isSaving = true);
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .updateResumeStyle(
        templateId: templateId,
        accentColor: _hexFor(_templateAccent(
          cvTemplateOptionForId(templateId) ?? cvPickerTemplates.first,
        )),
      );
      if (mounted) {
        await Navigator.of(context).pushAndRemoveUntil<void>(
          MaterialPageRoute(
            builder: (context) =>
                ResumePreviewScreen(resumeId: widget.resumeId),
          ),
              (route) => route.isFirst,
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save template: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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

