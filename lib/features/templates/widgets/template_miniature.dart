import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../template_catalog.dart';

class TemplateMiniature extends StatelessWidget {
  const TemplateMiniature({
    required this.templateId,
    required this.accentColor,
    this.width = 112,
    this.height = 144,
    super.key,
  });

  final String templateId;
  final Color accentColor;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.resumePage,
        borderRadius: BorderRadius.circular(5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(width: 112, height: 144, child: _buildArtwork()),
      ),
    );
  }

  Widget _buildArtwork() {
    final layoutId = cvTemplateLayoutId(templateId);
    if (layoutId == 'executive') {
      return _buildSidebar(const Color(0xFFF0F4F3), accentColor);
    }
    if (layoutId == 'split_sidebar') {
      return _buildSidebar(accentColor, Colors.white.withValues(alpha: 0.9));
    }
    if (layoutId == 'timeline') {
      return _buildTimeline();
    }
    if (layoutId == 'ats_clean') {
      return _buildAtsClean();
    }
    if (layoutId == 'photo_header') {
      return _buildPhotoHeader();
    }
    if (layoutId == 'creator_profile') {
      return _buildCreatorProfile();
    }

    final isModern = layoutId == 'modern';
    final isClassic = layoutId == 'classic';

    return Column(
      crossAxisAlignment: isClassic
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (isModern) Container(height: 8, color: accentColor),
        Padding(
          padding: EdgeInsets.fromLTRB(12, isModern ? 10 : 14, 12, 8),
          child: Column(
            crossAxisAlignment: isClassic
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Container(
                width: isClassic ? 56 : 64,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFF2D3433),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 44,
                height: 3,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              if (isClassic) ...[
                const SizedBox(height: 7),
                Container(height: 1.5, width: 82, color: accentColor),
              ],
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _lineStack(
              const Color(0xFF777F7D),
              count: isClassic ? 11 : 12,
              width: 82,
              sectionColor: accentColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSidebar(Color sidebarBg, Color sidebarLineColor) {
    return Row(
      children: [
        Container(
          width: 38,
          height: double.infinity,
          color: sidebarBg,
          padding: const EdgeInsets.fromLTRB(6, 12, 5, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: sidebarLineColor.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _lineStack(sidebarLineColor, count: 9, width: 25),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
            child: _lineStack(
              const Color(0xFF777F7D),
              count: 13,
              width: 54,
              sectionColor: accentColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCreatorProfile() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            ),
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: accentColor, width: 1.5),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 48,
                  height: 4,
                  color: const Color(0xFF2D3433),
                ),
                const SizedBox(height: 3),
                Container(width: 34, height: 2.5, color: accentColor),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _lineStack(
              const Color(0xFF777F7D),
              count: 7,
              width: 82,
              sectionColor: accentColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 62, height: 5, color: const Color(0xFF2D3433)),
          const SizedBox(height: 4),
          Container(width: 40, height: 3, color: accentColor),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                  ],
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _lineStack(
                    const Color(0xFF777F7D),
                    count: 11,
                    width: 68,
                    sectionColor: accentColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAtsClean() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 62, height: 5, color: const Color(0xFF2D3433)),
          const SizedBox(height: 5),
          Container(width: 38, height: 3, color: const Color(0xFF777F7D)),
          Container(
            height: 1,
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: const Color(0xFFB8BEBD),
          ),
          Expanded(
            child: _lineStack(const Color(0xFF777F7D), count: 12, width: 82),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoHeader() {
    return Column(
      children: [
        Container(
          height: 42,
          width: double.infinity,
          color: accentColor,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 44, height: 4, color: Colors.white),
                  const SizedBox(height: 3),
                  Container(
                    width: 32,
                    height: 2.5,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: _lineStack(
            const Color(0xFF777F7D),
            count: 10,
            width: 82,
            sectionColor: accentColor,
          ),
        ),
      ],
    );
  }

  Widget _lineStack(
      Color lineColor, {
        required int count,
        required double width,
        Color? sectionColor,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < count; index++) ...[
          if (index % 4 == 0)
            Container(
              width: width * 0.56,
              height: 3,
              margin: const EdgeInsets.only(top: 3, bottom: 4),
              color: sectionColor ?? lineColor,
            )
          else
            Container(
              width: width * (index.isEven ? 0.96 : 0.72),
              height: 2,
              margin: const EdgeInsets.only(bottom: 4),
              color: lineColor,
            ),
        ],
      ],
    );
  }
}