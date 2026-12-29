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
    // One surface only: the page preview fills the card, with the name below.
    return Material(
      color: AppColors.surface,
      elevation: 3,
      shadowColor: const Color(0x557A3E1D),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.outline,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        key: ValueKey('template-card-${template.id}'),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(radius: 5, backgroundColor: tint),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      template.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}