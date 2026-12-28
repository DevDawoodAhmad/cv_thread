import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../resumes_list/presentation/resumes_providers.dart';
import '../templates/template_catalog.dart';
import '../templates/widgets/template_catalog_card.dart';

class CreateLaunchpadScreen extends ConsumerStatefulWidget {
  const CreateLaunchpadScreen({required this.onResumeCreated, super.key});

  final ValueChanged<Resume> onResumeCreated;

  @override
  ConsumerState<CreateLaunchpadScreen> createState() =>
      _CreateLaunchpadScreenState();
}

class _CreateLaunchpadScreenState extends ConsumerState<CreateLaunchpadScreen> {
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  String? _titleError;
  String _selectedTemplateId = 'modern';

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final savedResumes =
        ref.watch(resumesListProvider).asData?.value ?? const <Resume>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
          children: [
            Text(
              'Create',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start with a name. Your CV stays saved on this device.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 32),
            Text(
              'Choose a template first',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              key: const ValueKey('create_template_gallery'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              itemCount: cvPickerTemplates.length,
              itemBuilder: (context, index) {
                final template = cvPickerTemplates[index];
                return TemplateCatalogCard(
                  template: template,
                  accentColor: AppColors.primary,
                  selected: template.id == _selectedTemplateId,
                  onTap: () =>
                      setState(() => _selectedTemplateId = template.id),
                );
              },
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.raisedSurface,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: AppColors.primary,
                    size: 32,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Give your next CV a name',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('create_title_field'),
                    controller: _titleController,
                    focusNode: _titleFocus,
                    // Keeps the button in view when the field is focused.
                    scrollPadding: const EdgeInsets.all(96),
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: 'e.g. Product Designer',
                      labelText: 'Resume title',
                      errorText: _titleError,
                    ),
                    onChanged: (_) => setState(() => _titleError = null),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey('create_resume_button'),
                      onPressed: _creating ? null : _createResume,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Create and open Editor'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: savedResumes.isEmpty
                          ? null
                          : () => widget.onResumeCreated(savedResumes.first),
                      icon: const Icon(Icons.folder_open_outlined),
                      label: const Text('Open a saved CV'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _DefaultSectionsNote(),
          ],
        ),
      ),
    );
  }

  bool _creating = false;

  Future<void> _createResume() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      await _runCreateResume();
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _runCreateResume() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Type a title here to continue.');
      _titleFocus.requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a title for your resume first.')),
      );
      return;
    }

    final resume = await ref
        .read(resumesListProvider.notifier)
        .createResumeAndReturn(title, templateId: _selectedTemplateId);
    if (!mounted) {
      return;
    }
    if (resume == null) {
      final error = ref.read(resumesListProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error == null
                ? 'Could not create resume.'
                : 'Could not create resume: $error',
          ),
        ),
      );
      return;
    }
    widget.onResumeCreated(resume);
  }
}

class _DefaultSectionsNote extends StatelessWidget {
  const _DefaultSectionsNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline, color: AppColors.primary),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your CV includes Personal, Education, Experience, Skills, and Extras.',
              style: TextStyle(color: AppColors.secondaryText),
            ),
          ),
        ],
      ),
    );
  }
}
