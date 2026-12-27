import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../template_catalog.dart';
import 'template_miniature.dart';

class TemplateSelectorStrip extends StatelessWidget {
  const TemplateSelectorStrip({
    required this.selectedTemplateId,
    required this.accentColor,
    required this.onSelected,
    super.key,
  });

  final String selectedTemplateId;
  final Color accentColor;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 116,
      child: ListView.separated(
        key: const ValueKey('bottom_template_strip'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        itemCount: cvPickerTemplates.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final template = cvPickerTemplates[index];
          final selected = template.id == selectedTemplateId;
          return SizedBox(
            width: 112,
            child: Material(
              color: AppColors.raisedSurface,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              child: InkWell(
                key: ValueKey('template-strip-${template.id}'),
                onTap: () => onSelected(template.id),
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(5, 4, 5, 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    border: Border.all(
                      color: selected ? AppColors.primary : Colors.transparent,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TemplateMiniature(
                        templateId: template.id,
                        accentColor: accentColor,
                        width: 34,
                        height: 44,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        template.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected
                              ? AppColors.primary
                              : AppColors.primaryText,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${template.columnCount}-Col · '
                            '${template.supportsPhoto ? 'Photo' : 'ATS / No-Photo'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 8,
                        ),
                      ),
                      Text(
                        template.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
