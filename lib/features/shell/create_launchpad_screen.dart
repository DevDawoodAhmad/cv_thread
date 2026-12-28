import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../resumes_list/presentation/resumes_providers.dart';
import '../templates/template_catalog.dart';
import '../templates/widgets/template_catalog_card.dart';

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

  Color _accentFor(CvTemplateOption template) => switch (template.category) {
    'Modern' => AppColors.templateBlue,
    'Minimal' => AppColors.templateIndigo,
    'Classic' => AppColors.templateAmber,
    'Executive' => AppColors.templateEmerald,
    'Creative' => AppColors.templatePlum,
    _ => AppColors.primary,
  };

  String _hexFor(Color color) =>
      '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    final templates = cvPickerTemplates;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
              child: Text(
                'Templates',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'Choose a design to start your next CV.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.secondaryText),
              ),
            ),
            Expanded(
              child: GridView.builder(
                key: const ValueKey('create_template_gallery'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.70,
                ),
                itemCount: templates.length,
                itemBuilder: (context, index) {
                  final template = templates[index];
                  final accent = _accentFor(template);
                  return TemplateCatalogCard(
                    template: template,
                    accentColor: accent,
                    selected: false,
                    onTap: () => _create(template.id, _hexFor(accent)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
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
