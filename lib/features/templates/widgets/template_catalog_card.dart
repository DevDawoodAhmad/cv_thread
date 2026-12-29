import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../template_catalog.dart';
import '../template_tints.dart';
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
    final tint = templateTint(template.id);
    return Material(
      color: AppColors.surface,
      elevation: 3,
      shadowColor: const Color(0x557A3E1D),
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        key: ValueKey('template-card-${template.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(
              color: selected ? tint : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: TemplateMiniature(
                      templateId: template.id,
                      accentColor: accentColor,
                      width: 82,
                      height: 106,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                template.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: tint,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}