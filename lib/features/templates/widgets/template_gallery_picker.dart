import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../template_catalog.dart';
import 'template_catalog_card.dart';

Future<String?> showTemplateGalleryPicker(
    BuildContext context, {
      String initialTemplateId = 'modern',
    }) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    builder: (context) =>
        _TemplateGalleryPicker(initialTemplateId: initialTemplateId),
  );
}

class _TemplateGalleryPicker extends StatefulWidget {
  const _TemplateGalleryPicker({required this.initialTemplateId});

  final String initialTemplateId;

  @override
  State<_TemplateGalleryPicker> createState() => _TemplateGalleryPickerState();
}

class _TemplateGalleryPickerState extends State<_TemplateGalleryPicker> {
  late String _selectedTemplateId = widget.initialTemplateId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.88,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Choose a template first',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Your selection is saved before you enter resume details.',
              style: TextStyle(color: AppColors.secondaryText),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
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
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('confirm_template_first'),
                  onPressed: () =>
                      Navigator.of(context).pop(_selectedTemplateId),
                  child: const Text('Continue with this template'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
