import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../editor/presentation/editor_providers.dart';
import '../preview/resume_preview_screen.dart';
import 'template_catalog.dart';
import 'template_tints.dart';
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
  static const _thumbExtent = 68.0;
  String? _selectedTemplateId;
  bool _isSaving = false;
  PageController? _pages;
  final _thumbs = ScrollController();

  @override
  void dispose() {
    _pages?.dispose();
    _thumbs.dispose();
    super.dispose();
  }

  void _followThumbnail(int i) {
    if (!_thumbs.hasClients) return;
    final view = _thumbs.position.viewportDimension;
    final target = 14 + i * _thumbExtent - (view - _thumbExtent) / 2;
    _thumbs.animateTo(
      target.clamp(0.0, _thumbs.position.maxScrollExtent),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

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
          _pages ??= PageController(viewportFraction: 0.78, initialPage: index);
          final current = templates[index];
          void goTo(int i) => _pages!.animateToPage(i,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic);

          return SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    key: const ValueKey('template_swipe_carousel'),
                    controller: _pages,
                    physics: const BouncingScrollPhysics(),
                    itemCount: templates.length,
                    onPageChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedTemplateId = templates[i].id);
                      _followThumbnail(i);
                    },
                    itemBuilder: (context, i) {
                      final t = templates[i];
                      return _Tilt(
                        controller: _pages!,
                        index: i,
                        child: GestureDetector(
                          key: ValueKey('template-card-${t.id}'),
                          onTap: () => goTo(i),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Center(
                              child: FittedBox(
                                child: TemplateMiniature(
                                  templateId: t.id,
                                  accentColor: _templateAccent(t),
                                  width: 280,
                                  height: 396,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    key: ValueKey(current.id),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: templateTint(current.id),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      current.label,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 76,
                  child: ListView.builder(
                    key: const ValueKey('template_thumbnail_rail'),
                    controller: _thumbs,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemExtent: _thumbExtent,
                    itemCount: templates.length,
                    itemBuilder: (context, i) => GestureDetector(
                      onTap: () => goTo(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            width: 2.5,
                            color: i == index
                                ? templateTint(templates[i].id)
                                : Colors.transparent,
                          ),
                        ),
                        child: FittedBox(
                          child: TemplateMiniature(
                            templateId: templates[i].id,
                            accentColor: _templateAccent(templates[i]),
                            width: 52,
                            height: 70,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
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

/// Scales, fades and turns each card in step with the finger.
class _Tilt extends StatelessWidget {
  const _Tilt({
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: RepaintBoundary(child: child),
    builder: (context, child) {
      final page = controller.hasClients &&
          controller.position.hasContentDimensions
          ? controller.page ?? index.toDouble()
          : controller.initialPage.toDouble();
      final turn = (page - index).clamp(-1.0, 1.0);
      final away = turn.abs();
      return Opacity(
        opacity: 1 - away * 0.4,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..multiply(Matrix4.translationValues(0, away * 22, 0))
            ..rotateY(turn * 0.35)
            ..multiply(Matrix4.diagonal3Values(1 - away * 0.14, 1 - away * 0.14, 1)),
          child: child,
        ),
      );
    },
  );
}