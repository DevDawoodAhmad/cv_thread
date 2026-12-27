import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/cv_typography.dart';
import '../../domain/models/link_brand.dart';
import '../../domain/models/personal_details.dart';
import '../../domain/models/resume_editor_data.dart';
import '../../domain/models/resume_layout.dart';
import '../editor/presentation/editor_providers.dart';
import '../editor/user_details_editor_screen.dart';
import '../export/export_resume_screen.dart';
import '../templates/template_catalog.dart';
import '../templates/widgets/template_selector_strip.dart';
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
  bool _isUpdatingStyle = false;
  bool _showControls = true;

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
          IconButton(
            key: const ValueKey('preview_edit_details'),
            tooltip: 'Edit details',
            onPressed: data == null
                ? null
                : () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (context) => UserDetailsEditorScreen(
                  resumeId: widget.resumeId,
                  returnOnSave: true,
                ),
              ),
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            key: const ValueKey('toggle_preview_controls'),
            tooltip: _showControls ? 'Hide controls' : 'Show controls',
            onPressed: () => setState(() => _showControls = !_showControls),
            icon: Icon(_showControls ? Icons.fullscreen : Icons.tune),
          ),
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
                            style: TextStyle(color: AppColors.secondaryText),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ResumeDocumentPreview(
                    document: resumeData,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: data == null || !_showControls
          ? null
          : Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TemplateSelectorStrip(
            selectedTemplateId: data.resume.templateId,
            accentColor: _parseAccentColor(data.resume.accentColor),
            onSelected: (value) => _updateStyle(templateId: value),
          ),
          _StyleCustomizationPanel(
            data: data,
            activePanel: _activePanel,
            isUpdatingStyle: _isUpdatingStyle,
            onPanelSelected: (panel) =>
                setState(() => _activePanel = panel),
            onLayoutChanged: (layout) => _updateStyle(layout: layout),
            onSectionRenamed: _renameSection,
            onAccentSelected: (value) => _updateStyle(accentColor: value),
            onHeadingFontSelected: (value) =>
                _updateStyle(headingFont: value),
            onBodyFontSelected: (value) => _updateStyle(bodyFont: value),
          ),
        ],
      ),
    );
  }

  Future<void> _renameSection(int sectionId, String title) async {
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .renameSection(sectionId, title);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not rename section: $error')),
        );
      }
    }
  }

  Future<void> _updateStyle({
    String? templateId,
    String? accentColor,
    String? headingFont,
    String? bodyFont,
    ResumeLayout? layout,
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
        layout: layout,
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
    required this.isUpdatingStyle,
    required this.onPanelSelected,
    required this.onLayoutChanged,
    required this.onSectionRenamed,
    required this.onAccentSelected,
    required this.onHeadingFontSelected,
    required this.onBodyFontSelected,
  });

  final ResumeEditorData data;
  final _PreviewCustomization activePanel;
  final bool isUpdatingStyle;
  final ValueChanged<_PreviewCustomization> onPanelSelected;
  final ValueChanged<ResumeLayout> onLayoutChanged;
  final void Function(int sectionId, String title) onSectionRenamed;
  final ValueChanged<String> onAccentSelected;
  final ValueChanged<String> onHeadingFontSelected;
  final ValueChanged<String> onBodyFontSelected;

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
                textScale: data.resume.layout.textScale,
                onHeadingSelected: onHeadingFontSelected,
                onBodySelected: onBodyFontSelected,
                onTextScaleChanged: (scale) => onLayoutChanged(
                  data.resume.layout.copyWith(textScale: scale),
                ),
              ),
              _PreviewCustomization.layout => _LayoutOptions(
                data: data,
                onChanged: onLayoutChanged,
                onSectionRenamed: onSectionRenamed,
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

class _LayoutOptions extends StatefulWidget {
  const _LayoutOptions({
    required this.data,
    required this.onChanged,
    required this.onSectionRenamed,
  });

  final void Function(int sectionId, String title) onSectionRenamed;

  final ResumeEditorData data;
  final ValueChanged<ResumeLayout> onChanged;

  @override
  State<_LayoutOptions> createState() => _LayoutOptionsState();
}

class _LayoutOptionsState extends State<_LayoutOptions> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Follows the slider while dragging. The page redraws on release.
  late ResumeLayout _draft = widget.data.resume.layout;

  @override
  void didUpdateWidget(_LayoutOptions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.resume.layout.encode() !=
        widget.data.resume.layout.encode()) {
      _draft = widget.data.resume.layout;
    }
  }

  Widget _slider(
      String key,
      String label,
      double value,
      double min,
      double max,
      ResumeLayout Function(double) apply,
      ) {
    return Row(
      children: [
        SizedBox(width: 104, child: _PanelLabel(label)),
        Expanded(
          child: Slider(
            key: ValueKey('layout-$key'),
            value: value,
            min: min,
            max: max,
            divisions: 20,
            onChanged: (next) => setState(() => _draft = apply(next)),
            onChangeEnd: (next) => widget.onChanged(apply(next)),
          ),
        ),
      ],
    );
  }

  /// Links this resume actually has, keyed by field label.
  Map<String, String> get _links {
    final personal = widget.data.sectionOf('personal');
    if (personal == null || personal.entries.isEmpty) {
      return const {};
    }
    return {
      for (final bullet in personal.entries.first.bullets)
        for (final label in professionalLinkLabels)
          if (bullet.content.startsWith('$label:'))
            label: bullet.content.substring(label.length + 1).trim(),
    };
  }

  Future<void> _rename(String label, String url) async {
    var name = _draft.linkNames[label] ?? LinkBrand.of(label, url).name;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Text shown for $label'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          maxLength: 40,
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(name.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    widget.onChanged(
      _draft.copyWith(linkNames: {..._draft.linkNames, label: result}),
    );
  }

  Future<void> _renameHeading(int sectionId, String current) async {
    var name = current;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename section'),
        content: TextFormField(
          initialValue: current,
          autofocus: true,
          maxLength: 40,
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(name.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty && mounted) {
      widget.onSectionRenamed(sectionId, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        cvTemplateSupportsPhoto(widget.data.resume.templateId) &&
            (widget.data.sectionOf('personal')?.entries.any(
                  (item) => item.entry.includePhoto && item.entry.photoPath != null,
            ) ??
                false);
    final links = _links;
    // Taller, with an always visible scrollbar, so people can tell that more
    // settings sit below the sliders.
    return SizedBox(
      height: (MediaQuery.sizeOf(context).height * 0.4).clamp(210.0, 360.0),
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          children: [
            const Text(
              'Scroll for links, page numbers and section names',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
            ),
            _slider(
              'text',
              'Text size',
              _draft.textScale,
              ResumeLayout.minTextScale,
              ResumeLayout.maxTextScale,
                  (v) => _draft.copyWith(textScale: v),
            ),
            _slider(
              'line',
              'Line spacing',
              _draft.lineGap,
              ResumeLayout.minLineGap,
              ResumeLayout.maxLineGap,
                  (v) => _draft.copyWith(lineGap: v),
            ),
            _slider(
              'section',
              'Section spacing',
              _draft.sectionSpacing,
              ResumeLayout.minSectionSpacing,
              ResumeLayout.maxSectionSpacing,
                  (v) => _draft.copyWith(sectionSpacing: v),
            ),
            _slider(
              'margin',
              'Page margins',
              _draft.pageMargin,
              ResumeLayout.minPageMargin,
              ResumeLayout.maxPageMargin,
                  (v) => _draft.copyWith(pageMargin: v),
            ),
            if (hasPhoto)
              _slider(
                'photo',
                'Photo circle',
                _draft.photoScale,
                ResumeLayout.minPhotoScale,
                ResumeLayout.maxPhotoScale,
                    (v) => _draft.copyWith(photoScale: v),
              ),
            if (links.isNotEmpty) ...[
              SwitchListTile(
                key: const ValueKey('layout-link-names'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Show links as icon and name'),
                subtitle: const Text('Off shows the full web address.'),
                value: _draft.linksAsNames,
                onChanged: (value) =>
                    widget.onChanged(_draft.copyWith(linksAsNames: value)),
              ),
              if (_draft.linksAsNames)
                for (final link in links.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(LinkBrand.of(link.key, link.value).icon),
                    title: Text(
                      _draft.linkNames[link.key]?.isNotEmpty == true
                          ? _draft.linkNames[link.key]!
                          : LinkBrand.of(link.key, link.value).name,
                    ),
                    trailing: const Icon(Icons.edit_outlined, size: 18),
                    onTap: () => _rename(link.key, link.value),
                  ),
            ],
            SwitchListTile(
              key: const ValueKey('layout-page-numbers'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Show page numbers'),
              value: _draft.showPageNumbers,
              onChanged: (value) =>
                  widget.onChanged(_draft.copyWith(showPageNumbers: value)),
            ),
            const _PanelLabel('Section names'),
            for (final item in widget.data.sections)
              if (item.section.type != 'personal' && item.section.id != null)
                ListTile(
                  key: ValueKey('preview-rename-${item.section.id}'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(item.section.title),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () =>
                      _renameHeading(item.section.id!, item.section.title),
                ),
            TextButton(
              onPressed: () => widget.onChanged(const ResumeLayout()),
              child: const Text('Reset layout'),
            ),
          ],
        ),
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
