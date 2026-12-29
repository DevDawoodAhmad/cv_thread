import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../templates/widgets/template_coverflow.dart';
import '../../core/motion.dart';
import '../../widgets/jewel_icon.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../resumes_list/presentation/resumes_providers.dart';
import '../templates/template_catalog.dart';
import '../templates/widgets/template_miniature.dart';

/// Templates tab: every design owns its accent colour; no global colour bar.
class CreateLaunchpadScreen extends ConsumerStatefulWidget {
  const CreateLaunchpadScreen({required this.onResumeCreated, super.key});
  final ValueChanged<Resume> onResumeCreated;

  @override
  ConsumerState<CreateLaunchpadScreen> createState() =>
      _CreateLaunchpadScreenState();
}

class _CreateLaunchpadScreenState extends ConsumerState<CreateLaunchpadScreen> {
  bool _creating = false;
  bool _grid = false;
  int _index = 0;
  Color _accentFor(CvTemplateOption template) => switch (template.id) {
    'modern' => AppColors.templateBlue,
    'minimal' => AppColors.templateIndigo,
    'classic' => AppColors.templateAmber,
    'executive' => AppColors.templateEmerald,
    'split_sidebar' => AppColors.templatePlum,
    _ => AppColors.templateCoral,
  };

  String _hexFor(Color color) =>
      '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    final templates = cvPickerTemplates;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                child: Tooltip(
                  message: _grid ? 'Swipe view' : 'Grid view',
                  child: PressScale(
                    child: GestureDetector(
                      onTap: () => setState(() => _grid = !_grid),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, a) => ScaleTransition(
                          scale: a,
                          child: FadeTransition(opacity: a, child: child),
                        ),
                        child: JewelIcon(
                          _grid
                              ? Icons.view_carousel_rounded
                              : Icons.grid_view_rounded,
                          key: ValueKey(_grid),
                          size: 46,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _grid ? _gallery(templates) : _deck(templates),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gallery(List<CvTemplateOption> templates) => GridView.builder(
    key: const ValueKey('create_template_gallery'),
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 240,
      crossAxisSpacing: 14,
      mainAxisSpacing: 16,
      childAspectRatio: 0.62,
    ),
    itemCount: templates.length,
    itemBuilder: (context, index) =>
        FadeSlideIn(order: index, child: _tile(templates[index])),
  );

  Widget _deck(List<CvTemplateOption> templates) {
    final index = _index.clamp(0, templates.length - 1);
    return Column(
      children: [
        Expanded(
          child: TemplateCoverflow(
            key: const ValueKey('create_template_gallery'),
            templates: templates,
            initialIndex: index,
            showLabel: false,
            accentFor: _accentFor,
            onChanged: (i) => setState(() => _index = i),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: FilledButton(
            onPressed: () => _start(templates[index]),
            child: const Text('Use this template'),
          ),
        ),
      ],
    );
  }

  Widget _page(CvTemplateOption template) => FittedBox(
    child: TemplateMiniature(
      templateId: template.id,
      accentColor: _accentFor(template),
      width: 224,
      height: 288,
    ),
  );

  Widget _tile(CvTemplateOption template) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Material(
              color: AppColors.raisedSurface,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              child: InkWell(
                key: ValueKey('template-card-${template.id}'),
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                onTap: () => _start(template),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: _page(template),
                ),
              ),
            ),
            Positioned(
              right: 4,
              bottom: 4,
              child: IconButton.filled(
                tooltip: 'Preview ${template.label}',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                ),
                icon: const Icon(Icons.open_in_full_rounded, size: 18),
                onPressed: () => _preview(template),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Text(
        template.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall,
      ),
      Text(
        template.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.secondaryText,
        ),
      ),
    ],
  );

  void _start(CvTemplateOption template) =>
      _create(template.id, _hexFor(_accentFor(template)));

  Future<void> _preview(CvTemplateOption template) async {
    final use = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.raisedSurface,
      builder: (sheet) => FractionallySizedBox(
        heightFactor: 0.9,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              Expanded(child: _page(template)),
              const SizedBox(height: 16),
              Text(template.label, style: Theme.of(sheet).textTheme.titleLarge),
              Text(
                '${template.description}. '
                    '${template.supportsPhoto ? 'Includes a photo.' : 'No photo.'}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.of(sheet).pop(true),
                child: const Text('Use this template'),
              ),
            ],
          ),
        ),
      ),
    );
    if (use == true && mounted) _start(template);
  }

  Future<void> _create(String templateId, String accentColor) async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      final title = await showDialog<String>(
        context: context,
        builder: (_) => const _NameDialog(),
      );
      if (title == null || !mounted) return;
      final resume = await ref
          .read(resumesListProvider.notifier)
          .createResumeAndReturn(
        title,
        templateId: templateId,
        accentColor: accentColor,
      );
      if (!mounted) return;
      if (resume == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create resume.')),
        );
        return;
      }
      widget.onResumeCreated(resume);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _controller = TextEditingController();
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _controller.text.trim();
    if (title.isEmpty || _done) return;
    _done = true;
    Navigator.of(context).pop(title);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
    ),
    title: const Text('Name your CV'),
    content: TextField(
      key: const ValueKey('create_title_field'),
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(
        labelText: 'Resume title',
        hintText: 'e.g. Product Designer',
      ),
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(
        key: const ValueKey('create_resume_button'),
        onPressed: _controller.text.trim().isEmpty ? null : _submit,
        child: const Text('Create'),
      ),
    ],
  );
}