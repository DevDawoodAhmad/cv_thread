import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../studio_styles.dart';
import '../template_catalog.dart';

class TemplateMiniature extends StatelessWidget {
  const TemplateMiniature({
    required this.templateId,
    required this.accentColor,
    this.width = 112,
    this.height = 144,
    this.framed = true,
    super.key,
  });

  final String templateId;
  final Color accentColor;
  final double width;
  final double height;

  /// False when a card already provides the edge and shadow.
  final bool framed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.resumePage,
        borderRadius: BorderRadius.circular(framed ? 5 : 0),
        boxShadow: !framed ? null : const [
          BoxShadow(
            color: Color(0x337A3E1D),
            blurRadius: 22,
            offset: Offset(0, 14),
          ),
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

  Widget _studio(StudioStyle s) {
    final ink = Color(s.ink), accent = Color(s.accent);
    // Draws a bar in place of each line of text.
    Widget t(String v, double size, [Color? c]) => Container(
        width: v.length * size * 0.46,
        height: size * 0.55,
        margin: EdgeInsets.symmetric(vertical: size * 0.3),
        decoration: BoxDecoration(
            color: c ?? ink.withValues(alpha: size > 7 ? 0.85 : 0.3),
            borderRadius: BorderRadius.circular(size)));
    Widget block(String title, List<String> lines) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          t(title, 8, accent),
          for (final l in lines) t(l, 5.2),
        ]));
    Widget dot(double d) => Container(
        width: d, height: d,
        decoration: BoxDecoration(color: accent, shape: BoxShape.circle));
    final centered = s.shape == 'squares' || s.shape == 'triangle';
    final single = s.shape == 'single';
    Widget wash(double d, int c) => Container(
        width: d, height: d,
        decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle));
    return FittedBox(
      fit: BoxFit.fill,
      child: Container(
        width: 210, height: 270, color: Color(s.page),
        child: Stack(children: [
          if (s.shape == 'circles') ...[
            Positioned(right: -25, top: -20, child: dot(70)),
            Positioned(left: -15, bottom: -30, child: dot(60)),
          ],
          if (s.shape == 'corner') ...[
            Positioned(left: -40, top: -45, child: wash(120, 0xFFE4F4CF)),
            Positioned(left: -35, bottom: -55, child: wash(100, 0xFFE6F0FF)),
          ],
          if (s.shape == 'splash')
            Positioned(left: -8, top: -12, child: wash(95, 0xFFC5F4E3)),
          if (s.shape == 'blush')
            Positioned(right: -45, top: -50, child: wash(140, 0xFFFBE0E5)),
          if (s.shape == 'squares')
            Positioned(left: 12, top: 12, child: ColoredBox(
                color: accent, child: const SizedBox.square(dimension: 9))),
          if (s.shape == 'triangle')
            Positioned(left: 55, top: 0, child: ClipPath(
                clipper: const _Point(),
                child: SizedBox(width: 100, height: 55, child: ColoredBox(color: accent)))),
          if (s.shape == 'block')
            Positioned(right: 12, top: 12, child: ColoredBox(
                color: accent, child: const SizedBox.square(dimension: 14))),
          if (s.shape == 'peach')
            const Positioned(right: 0, top: 0, child: SizedBox(width: 90, height: 85,
                child: ColoredBox(color: Color(0xFFFDEBDD)))),
          Positioned(left: centered ? 79 : 14, top: 16, child: Container(
              width: s.photoShape == 'circle' ? 52 : 50,
              height: s.photoShape == 'circle' ? 52 : 58,
              decoration: BoxDecoration(
                color: accent,
                shape: s.photoShape == 'circle' ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: s.photoShape == 'circle' ? null : BorderRadius.vertical(
                    top: Radius.circular(s.photoShape == 'arch' ? 25 : 4),
                    bottom: const Radius.circular(4)),
              ),
              child: Icon(Icons.person, size: 36, color: Color(s.page)))),
          Positioned(left: centered ? 0 : 76, top: centered ? 76 : 26, right: centered ? 0 : 10, child: Column(
              crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [t('Sara Khan', 15), t('Product Designer', 7, accent)])),
          Positioned(left: 14, top: centered ? 108 : 90, width: single ? 180 : 62, child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                block('Contact', ['sara@mail.com', '+92 300 0000000', 'Multan']),
                if (s.shape == 'triangle')
                  block('Short bio', ['Designer who ships', 'clear mobile apps']),
                block('Skills', ['User research', 'Prototyping', 'Figma', 'Design systems']),
                block('Languages', ['English', 'Urdu']),
                if (s.shape == 'triangle')
                  block('Education', ['BS Computer Science', '2019 - 2023']),
              ])),
          Positioned(left: single ? 14 : 86, top: single ? 188 : (centered ? 108 : 90), right: 10, child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                block('Experience', ['Product Designer, Studio One', '2023 - Present',
                  'Led the redesign of the mobile app', 'Built a shared component library']),
                if (s.shape != 'triangle')
                  block('Education', ['BS Computer Science', '2019 - 2023']),
                block('Projects', ['Booking app', 'Design handbook']),
              ])),
        ]),
      ),
    );
  }

  Widget _buildArtwork() {
    final layoutId = cvTemplateLayoutId(templateId);
    final studio = studioStyles[layoutId];
    if (studio != null) return _studio(studio);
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
class _Point extends CustomClipper<Path> {
  const _Point();

  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width / 2, size.height)
    ..close();

  @override
  bool shouldReclip(_Point oldClipper) => false;
}