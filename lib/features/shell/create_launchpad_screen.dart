import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../resumes_list/presentation/resumes_providers.dart';
import '../templates/template_catalog.dart';
import '../templates/widgets/template_catalog_card.dart';

/// The Templates tab: pick a colour, tap a design, name the CV.
class CreateLaunchpadScreen extends ConsumerStatefulWidget {
  const CreateLaunchpadScreen({required this.onResumeCreated, super.key});

  final ValueChanged<Resume> onResumeCreated;

  @override
  ConsumerState<CreateLaunchpadScreen> createState() =>
      _CreateLaunchpadScreenState();
}

const _accents = {
  'Teal': '#0E9488',
  'Mustard': '#C99700',
  'Navy': '#1E3A5F',
  'Coral': '#E05A47',
  'Slate': '#374151',
  'Forest': '#1F4D3A',
};

Color _color(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

class _CreateLaunchpadScreenState extends ConsumerState<CreateLaunchpadScreen> {
  String _accent = _accents.values.first;
  bool _creating = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                'Templates',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final accent in _accents.entries)
                    IconButton(
                      tooltip: accent.key,
                      onPressed: () => setState(() => _accent = accent.value),
                      icon: CircleAvatar(
                        radius: 15,
                        backgroundColor: _color(accent.value),
                        child: _accent == accent.value
                            ? const Icon(
                          Icons.check,
                          size: 18,
                          color: Colors.white,
                        )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                key: const ValueKey('create_template_gallery'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.7,
                ),
                itemCount: cvPickerTemplates.length,
                itemBuilder: (context, index) {
                  final template = cvPickerTemplates[index];
                  return TemplateCatalogCard(
                    template: template,
                    accentColor: _color(_accent),
                    selected: false,
                    onTap: () => _create(template.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _create(String templateId) async {
    if (_creating) return;
    _creating = true;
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
        accentColor: _accent,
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
      _creating = false;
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
  Widget build(BuildContext context) {
    return AlertDialog(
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
}
