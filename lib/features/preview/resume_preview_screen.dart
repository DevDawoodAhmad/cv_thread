import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/cv_typography.dart';
import '../../domain/models/resume_editor_data.dart';
import '../editor/presentation/editor_providers.dart';
import '../export/export_resume_screen.dart';
import '../templates/template_catalog.dart';
import '../templates/widgets/template_miniature.dart';
import 'widgets/resume_document_preview.dart';

enum _PreviewCustomization { color, font, layout }

const _accentPalette = [
  (label: 'Mint teal', value: '#2DD4BF'),
  (label: 'Deep teal', value: '#0E9488'),
  (label: 'Coral', value: '#E05A47'),
  (label: 'Navy', value: '#1E3A5F'),
  (label: 'Slate', value: '#374151'),
  (label: 'Forest', value: '#1B4D3E'),
];

class ResumePreviewScreen extends ConsumerStatefulWidget {
  const ResumePreviewScreen({required this.resumeId, super.key});

  final int resumeId;

  @override
  ConsumerState<ResumePreviewScreen> createState() =>
      _ResumePreviewScreenState();
}

class _ResumePreviewScreenState extends ConsumerState<ResumePreviewScreen> {
  _PreviewCustomization _activePanel = _PreviewCustomization.color;
  double _textScale = 1;
  bool _isUpdatingStyle = false;

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(resumeEditorProvider(widget.resumeId));
    final data = editor.asData?.value;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Preview'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              key: const ValueKey('export_button'),
              onPressed: data == null
                  ? null
                  : () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (context) =>
                            ExportResumeScreen(resumeId: widget.resumeId),
                      ),
                    ),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                shape: const StadiumBorder(),
              ),
              child: const Text('Export'),
            ),
          ),
        ],
      ),
      body: editor.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => _PreviewLoadError(
          error: error,
          onRetry: () =>
              ref.read(resumeEditorProvider(widget.resumeId).notifier).reload(),
        ),
        data: (resumeData) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'A4 page size · Recommended',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ResumeDocumentPreview(
                    document: resumeData,
                    textScale: _textScale,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: data == null
          ? null
          : _StyleCustomizationPanel(
              data: data,
              activePanel: _activePanel,
              textScale: _textScale,
              isUpdatingStyle: _isUpdatingStyle,
              onPanelSelected: (panel) => setState(() => _activePanel = panel),
              onTextScaleChanged: (scale) => setState(() => _textScale = scale),
              onAccentSelected: (value) => _updateStyle(accentColor: value),
              onHeadingFontSelected: (value) =>
                  _updateStyle(headingFont: value),
              onBodyFontSelected: (value) => _updateStyle(bodyFont: value),
              onTemplateSelected: (value) => _updateStyle(templateId: value),
            ),
    );
  }

  Future<void> _updateStyle({
    String? templateId,
    String? accentColor,
    String? headingFont,
    String? bodyFont,
  }) async {
    if (_isUpdatingStyle) {
      return;
    }
    setState(() => _isUpdatingStyle = true);
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .updateResumeStyle(
            templateId: templateId,
            accentColor: accentColor,
            headingFont: headingFont,
            bodyFont: bodyFont,
          );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save style: $error')));
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdatingStyle = false);
      }
    }
  }
}

class _StyleCustomizationPanel extends StatelessWidget {
  const _StyleCustomizationPanel({
    required this.data,
    required this.activePanel,
    required this.textScale,
    required this.isUpdatingStyle,
    required this.onPanelSelected,
    required this.onTextScaleChanged,
    required this.onAccentSelected,
    required this.onHeadingFontSelected,
    required this.onBodyFontSelected,
    required this.onTemplateSelected,
  });

  final ResumeEditorData data;
  final _PreviewCustomization activePanel;
  final double textScale;
  final bool isUpdatingStyle;
  final ValueChanged<_PreviewCustomization> onPanelSelected;
  final ValueChanged<double> onTextScaleChanged;
  final ValueChanged<String> onAccentSelected;
  final ValueChanged<String> onHeadingFontSelected;
  final ValueChanged<String> onBodyFontSelected;
  final ValueChanged<String> onTemplateSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  for (final panel in _PreviewCustomization.values)
                    Expanded(
                      child: TextButton(
                        key: ValueKey('style-tab-${panel.name.toLowerCase()}'),
                        onPressed: () => onPanelSelected(panel),
                        style: TextButton.styleFrom(
                          foregroundColor: activePanel == panel
                              ? AppColors.primary
                              : AppColors.secondaryText,
                        ),
                        child: Text(switch (panel) {
                          _PreviewCustomization.color => 'Color',
                          _PreviewCustomization.font => 'Font',
                          _PreviewCustomization.layout => 'Layout',
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              color: AppColors.raisedSurface,
              child: Align(
                alignment: switch (activePanel) {
                  _PreviewCustomization.color => Alignment.centerLeft,
                  _PreviewCustomization.font => Alignment.center,
                  _PreviewCustomization.layout => Alignment.centerRight,
                },
                child: FractionallySizedBox(
                  widthFactor: 1 / 3,
                  child: ColoredBox(color: AppColors.primary),
                ),
              ),
            ),
            if (isUpdatingStyle)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.primary,
                backgroundColor: AppColors.surface,
              ),
            switch (activePanel) {
              _PreviewCustomization.color => _ColorOptions(
                selectedColor: data.resume.accentColor,
                onSelected: onAccentSelected,
              ),
              _PreviewCustomization.font => _FontOptions(
                headingFont: data.resume.headingFont,
                bodyFont: data.resume.bodyFont,
                textScale: textScale,
                onHeadingSelected: onHeadingFontSelected,
                onBodySelected: onBodyFontSelected,
                onTextScaleChanged: onTextScaleChanged,
              ),
              _PreviewCustomization.layout => _LayoutOptions(
                selectedTemplateId: data.resume.templateId,
                accentColor: _parseAccentColor(data.resume.accentColor),
                onSelected: onTemplateSelected,
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _ColorOptions extends StatelessWidget {
  const _ColorOptions({required this.selectedColor, required this.onSelected});

  final String selectedColor;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final option in _accentPalette)
            Semantics(
              button: true,
              label: option.label,
              selected: selectedColor.toUpperCase() == option.value,
              child: InkWell(
                key: ValueKey('accent-${option.value.substring(1)}'),
                customBorder: const CircleBorder(),
                onTap: () => onSelected(option.value),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _parseAccentColor(option.value),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selectedColor.toUpperCase() == option.value
                          ? AppColors.primaryText
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: selectedColor.toUpperCase() == option.value
                      ? const Icon(
                          Icons.check,
                          size: 18,
                          color: AppColors.background,
                        )
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FontOptions extends StatelessWidget {
  const _FontOptions({
    required this.headingFont,
    required this.bodyFont,
    required this.textScale,
    required this.onHeadingSelected,
    required this.onBodySelected,
    required this.onTextScaleChanged,
  });

  final String headingFont;
  final String bodyFont;
  final double textScale;
  final ValueChanged<String> onHeadingSelected;
  final ValueChanged<String> onBodySelected;
  final ValueChanged<double> onTextScaleChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 182,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        children: [
          const _PanelLabel('Heading'),
          _HorizontalChoiceRow(
            options: CvTypography.headingFamilies,
            selected: headingFont,
            keyPrefix: 'heading-font',
            onSelected: onHeadingSelected,
          ),
          const SizedBox(height: 4),
          const _PanelLabel('Body'),
          _HorizontalChoiceRow(
            options: CvTypography.bodyFamilies,
            selected: bodyFont,
            keyPrefix: 'body-font',
            onSelected: onBodySelected,
          ),
          const SizedBox(height: 4),
          const _PanelLabel('Text size'),
          Wrap(
            spacing: 8,
            children: [
              for (final (label, scale) in [
                ('Small', 0.88),
                ('Medium', 1.0),
                ('Large', 1.16),
              ])
                ChoiceChip(
                  key: ValueKey('text-size-${label.toLowerCase()}'),
                  label: Text(label),
                  selected: textScale == scale,
                  onSelected: (_) => onTextScaleChanged(scale),
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.raisedSurface,
                  labelStyle: TextStyle(
                    color: textScale == scale
                        ? AppColors.background
                        : AppColors.secondaryText,
                  ),
                  side: BorderSide.none,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HorizontalChoiceRow extends StatelessWidget {
  const _HorizontalChoiceRow({
    required this.options,
    required this.selected,
    required this.keyPrefix,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final String keyPrefix;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey(
                  '$keyPrefix-${option.toLowerCase().replaceAll(' ', '-')}',
                ),
                label: Text(option),
                selected: selected == option,
                onSelected: (_) => onSelected(option),
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.raisedSurface,
                labelStyle: TextStyle(
                  color: selected == option
                      ? AppColors.background
                      : AppColors.secondaryText,
                ),
                side: BorderSide.none,
              ),
            ),
        ],
      ),
    );
  }
}

class _PanelLabel extends StatelessWidget {
  const _PanelLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.secondaryText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LayoutOptions extends StatelessWidget {
  const _LayoutOptions({
    required this.selectedTemplateId,
    required this.accentColor,
    required this.onSelected,
  });

  final String selectedTemplateId;
  final Color accentColor;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: cvTemplateOptions.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final template = cvTemplateOptions[index];
          final selected = template.id == selectedTemplateId;
          return InkWell(
            key: ValueKey('layout-template-${template.id}'),
            onTap: () => onSelected(template.id),
            borderRadius: BorderRadius.circular(8),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: selected ? AppColors.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: TemplateMiniature(
                    templateId: template.id,
                    accentColor: accentColor,
                    width: 52,
                    height: 66,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  template.label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.primary
                        : AppColors.secondaryText,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PreviewLoadError extends StatelessWidget {
  const _PreviewLoadError({required this.error, required this.onRetry});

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
              'Could not load preview: $error',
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
