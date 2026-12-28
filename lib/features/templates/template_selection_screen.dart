import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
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
  late final PageController _pageController = PageController(
    viewportFraction: 0.78,
  );

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Color _templateAccent(CvTemplateOption template) {
    return switch (template.category) {
      'Modern' => AppColors.templateBlue,
      'Minimal' => AppColors.templateIndigo,
      'Classic' => AppColors.templateAmber,
      'Executive' => AppColors.templateEmerald,
      'Creative' => AppColors.templatePlum,
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(resumeEditorProvider(widget.resumeId));
    final savedTemplateId = editor.asData?.value.resume.templateId;
    final selectedTemplateId = _selectedTemplateId ??
        (cvTemplateOptionForId(savedTemplateId ?? '') != null
            ? cvTemplateLayoutId(savedTemplateId!)
            : 'modern');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Choose a template'),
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
          final templates = cvPickerTemplates
              .where((template) =>
          _activeFilter == 'All' ||
              template.category == _activeFilter)
              .toList(growable: false);
          final selectedIndex = templates.indexWhere(
                (template) => template.id == selectedTemplateId,
          );
          final safeIndex = selectedIndex < 0 ? 0 : selectedIndex;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                _pageController.hasClients &&
                _pageController.page?.round() != safeIndex) {
              _pageController.jumpToPage(safeIndex);
            }
          });

          return Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  children: [
                    for (final filter in templateFilterCategories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: ValueKey('template-filter-$filter'),
                          label: Text(filter),
                          selected: _activeFilter == filter,
                          onSelected: (_) {
                            final filtered = cvPickerTemplates
                                .where((template) =>
                            filter == 'All' || template.category == filter)
                                .toList(growable: false);
                            setState(() {
                              _activeFilter = filter;
                              _selectedTemplateId = filtered.isEmpty
                                  ? null
                                  : filtered.first.id;
                            });
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted && _pageController.hasClients) {
                                _pageController.jumpToPage(0);
                              }
                            });
                          },
                          selectedColor:
                          AppColors.primary.withValues(alpha: 0.22),
                          backgroundColor: AppColors.surface,
                          labelStyle: TextStyle(
                            color: _activeFilter == filter
                                ? AppColors.primary
                                : AppColors.secondaryText,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide(
                            color: _activeFilter == filter
                                ? AppColors.primary
                                : AppColors.outline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: PageView.builder(
                  key: const ValueKey('template_swipe_carousel'),
                  controller: _pageController,
                  itemCount: templates.length,
                  onPageChanged: (index) {
                    setState(() => _selectedTemplateId = templates[index].id);
                  },
                  itemBuilder: (context, index) {
                    final template = templates[index];
                    final accent = _templateAccent(template);
                    final selected = template.id == selectedTemplateId;
                    return AnimatedScale(
                      scale: selected ? 1 : 0.94,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(5, 10, 5, 14),
                        child: Material(
                          color: accent.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(26),
                          child: InkWell(
                            key: ValueKey('template-card-${template.id}'),
                            borderRadius: BorderRadius.circular(26),
                            onTap: () {
                              setState(
                                      () => _selectedTemplateId = template.id);
                              _pageController.animateToPage(
                                templates.indexOf(template),
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding:
                              const EdgeInsets.fromLTRB(14, 14, 14, 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: selected
                                      ? accent
                                      : AppColors.outline,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: TemplateMiniature(
                                        templateId: template.id,
                                        accentColor: accent,
                                        width: 190,
                                        height: 246,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    template.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                      color: AppColors.primaryText,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Text(
                'Swipe to explore ${templates.length} designs',
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 72,
                child: ListView.separated(
                  key: const ValueKey('template_thumbnail_rail'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: templates.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 9),
                  itemBuilder: (context, index) {
                    final template = templates[index];
                    final selected = template.id == selectedTemplateId;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 54,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? _templateAccent(template)
                                : AppColors.outline,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: TemplateMiniature(
                          templateId: template.id,
                          accentColor: _templateAccent(template),
                          width: 46,
                          height: 60,
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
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
            ],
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
