import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../template_catalog.dart';
import 'template_miniature.dart';

class TemplateCatalogCard extends StatelessWidget {
  const TemplateCatalogCard({
    required this.template,
    required this.accentColor,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final CvTemplateOption template;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? AppColors.primary : AppColors.surface;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        key: ValueKey('template-card-${template.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: borderColor, width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: TemplateMiniature(
                      templateId: template.id,
                      accentColor: accentColor,
                      width: 66,
                      height: 85,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                template.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 3,
                children: [
                  _Badge(
                    label: template.supportsPhoto ? 'Photo' : 'ATS / No-Photo',
                  ),
                  _Badge(label: '${template.columnCount}-Col'),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                template.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.raisedSurface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 8,
          height: 1.1,
        ),
      ),
    );
  }
}
