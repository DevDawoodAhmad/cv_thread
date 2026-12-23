import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../editor/editor_placeholder_screen.dart';
import '../resumes_list/presentation/resumes_providers.dart';

class CreateLaunchpadScreen extends ConsumerStatefulWidget {
  const CreateLaunchpadScreen({required this.onResumeCreated, super.key});

  final ValueChanged<Resume> onResumeCreated;

  @override
  ConsumerState<CreateLaunchpadScreen> createState() =>
      _CreateLaunchpadScreenState();
}

class _CreateLaunchpadScreenState extends ConsumerState<CreateLaunchpadScreen> {
  final TextEditingController _titleController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = _titleController.text.trim();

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
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Product Designer',
                      labelText: 'Resume title',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: title.isEmpty ? null : _createResume,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Create and open Editor'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (context) => EditorPlaceholderScreen(
                              title: title.isEmpty ? 'Untitled Resume' : title,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Open Editor placeholder'),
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

  Future<void> _createResume() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      return;
    }

    final resume = await ref
        .read(resumesListProvider.notifier)
        .createResumeAndReturn(title);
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
              'Your new CV starts with Summary, Experience, Education, and Skills.',
              style: TextStyle(color: AppColors.secondaryText),
            ),
          ),
        ],
      ),
    );
  }
}
