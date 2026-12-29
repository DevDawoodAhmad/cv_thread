import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../resumes_list/presentation/resumes_providers.dart';
import '../templates/template_catalog.dart';
import '../templates/template_tints.dart';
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
  String _category = 'All';
  bool _grid = false;
  int _index = 0;
  static const _thumbExtent = 68.0;
  final _pages = PageController(viewportFraction: 0.78, keepPage: false);
  final _thumbs = ScrollController();

  @override
  void dispose() {
    _pages.dispose();
    _thumbs.dispose();
    super.dispose();
  }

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
    // Some categories have no design of their own in the picker.
    final categories = templateFilterCategories.where(
          (c) => c == 'All' || cvPickerTemplates.any((t) => t.category == c),
    );
    final templates = cvPickerTemplates
        .where((t) => _category == 'All' || t.category == _category)
        .toList();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Template studio',
                      style: text.headlineSmall?.copyWith(
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _grid ? 'Swipe view' : 'Grid view',
                    icon: Icon(
                      _grid
                          ? Icons.view_carousel_rounded
                          : Icons.grid_view_rounded,
                    ),
                    onPressed: () => setState(() {
                      _grid = !_grid;
                      _index = 0;
                    }),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Find the design that fits you.',
                style: text.bodySmall?.copyWith(
                  color: AppColors.secondaryText,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
              child: Row(
                children: [
                  for (final c in categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: c == _category,
                        showCheckmark: false,
                        backgroundColor: AppColors.surface,
                        selectedColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.outline),
                        labelStyle: TextStyle(
                          color: c == _category
                              ? AppColors.background
                              : AppColors.primaryText,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _category = c;
                            _index = 0;
                          });
                          if (_pages.hasClients) _pages.jumpToPage(0);
                          if (_thumbs.hasClients) _thumbs.jumpTo(0);
                        },
                      ),
                    ),
                ],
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
    itemBuilder: (context, index) => _tile(templates[index]),
  );

  void _goTo(int i) => _pages.animateToPage(
    i,
    duration: const Duration(milliseconds: 380),
    curve: Curves.easeOutCubic,
  );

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

  Widget _miniature(CvTemplateOption t, double width, double height) =>
      FittedBox(
        child: TemplateMiniature(
          templateId: t.id,
          accentColor: _accentFor(t),
          width: width,
          height: height,
        ),
      );

  /// Same swipe as the "Choose a template" screen.
  Widget _deck(List<CvTemplateOption> templates) {
    final index = _index.clamp(0, templates.length - 1);
    final current = templates[index];
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            key: const ValueKey('create_template_gallery'),
            controller: _pages,
            itemCount: templates.length,
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _index = i);
              _followThumbnail(i);
            },
            itemBuilder: (context, i) => _card(templates[i], i, index),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Container(
            key: ValueKey(current.id),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: templateTint(current.id),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              current.label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 76,
          child: ListView.builder(
            controller: _thumbs,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemExtent: _thumbExtent,
            itemCount: templates.length,
            itemBuilder: (context, i) => GestureDetector(
              onTap: () => _goTo(i),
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
                child: _miniature(templates[i], 52, 70),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: FilledButton(
            onPressed: () => _start(current),
            child: const Text('Use this template'),
          ),
        ),
      ],
    );
  }

  /// Turns side cards away from the viewer as the carousel moves.
  Widget _card(CvTemplateOption template, int i, int index) => AnimatedBuilder(
    animation: _pages,
    child: AnimatedScale(
      scale: i == index ? 1 : 0.88,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      child: GestureDetector(
        key: ValueKey('template-card-${template.id}'),
        onTap: () => _goTo(i),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Center(child: _miniature(template, 280, 396)),
        ),
      ),
    ),
    builder: (context, child) {
      final page =
      _pages.hasClients && _pages.position.hasContentDimensions
          ? _pages.page ?? i.toDouble()
          : _index.toDouble();
      final turn = (page - i).clamp(-1.0, 1.0);
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(turn * 0.42),
        child: child,
      );
    },
  );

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