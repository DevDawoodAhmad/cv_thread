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
      return _buildExecutive();
    }
    if (layoutId == 'split_sidebar') {
      return _buildSplitSidebar();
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
                Container(height: 1, width: 82, color: const Color(0xFFB8BEBD)),
              ],
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: isModern
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: double.infinity,
                        color: const Color(0xFFF0F4F3),
                        padding: const EdgeInsets.only(top: 5),
                        child: _lineStack(accentColor, count: 5, width: 17),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _lineStack(
                          const Color(0xFF777F7D),
                          count: 9,
                          width: 54,
                        ),
                      ),
                    ],
                  )
                : _lineStack(
                    const Color(0xFF777F7D),
                    count: isClassic ? 11 : 13,
                    width: 78,
                    sectionColor: accentColor,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSplitSidebar() {
    return Row(
      children: [
        Container(
          width: 31,
          height: double.infinity,
          color: const Color(0xFFEAF0EF),
          padding: const EdgeInsets.fromLTRB(5, 14, 4, 8),
          child: _lineStack(accentColor, count: 8, width: 21),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 50, height: 5, color: const Color(0xFF2D3433)),
                const SizedBox(height: 5),
                Container(width: 36, height: 3, color: accentColor),
                const SizedBox(height: 10),
                Expanded(
                  child: _lineStack(
                    const Color(0xFF777F7D),
                    count: 10,
                    width: 47,
                    sectionColor: accentColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeline() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 14, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 2, height: double.infinity, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: _lineStack(
              const Color(0xFF777F7D),
              count: 13,
              width: 68,
              sectionColor: accentColor,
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
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 23,
              height: 23,
              margin: const EdgeInsets.only(left: 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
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

  Widget _buildExecutive() {
    return Row(
      children: [
        Container(width: 6, height: double.infinity, color: accentColor),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 13, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 62, height: 6, color: const Color(0xFF2D3433)),
                const SizedBox(height: 6),
                Container(width: 38, height: 3, color: accentColor),
                const SizedBox(height: 9),
                Container(
                  height: 1,
                  width: double.infinity,
                  color: const Color(0xFFB8BEBD),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _lineStack(
                    const Color(0xFF777F7D),
                    count: 7,
                    width: 76,
                    sectionColor: accentColor,
                  ),
                ),
              ],
            ),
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
