import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/cv_typography.dart';
import '../../../domain/models/bullet.dart';
import '../../../domain/models/personal_details.dart';
import '../../../domain/models/resume_date_format.dart';
import '../../../domain/models/resume_editor_data.dart';
import '../../../features/templates/template_catalog.dart';
import '../../../widgets/local_profile_photo.dart';

class ResumeDocumentPreview extends StatelessWidget {
  ResumeDocumentPreview({
    required ResumeEditorData document,
    this.textScale = 1,
    super.key,
  }) : document = document.forOutput;

  final ResumeEditorData document;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final accent = _parseAccentColor(document.resume.accentColor);
    final headingFont =
    CvTypography.headingFamilies.contains(document.resume.headingFont)
        ? document.resume.headingFont
        : CvTypography.defaultHeadingFamily;
    final bodyFont =
    CvTypography.bodyFamilies.contains(document.resume.bodyFont)
        ? document.resume.bodyFont
        : CvTypography.defaultBodyFamily;
    final textStyle = _DocumentTextStyle(
      headingFont: headingFont,
      bodyFont: bodyFont,
      accent: accent,
      scale: textScale,
    );

    final layoutId = cvTemplateLayoutId(document.resume.templateId);
    final isSidebarLayout =
        layoutId == 'executive' || layoutId == 'split_sidebar';

    return AspectRatio(
      key: const ValueKey('resume_document_preview'),
      aspectRatio: 210 / 297,
      child: Material(
        color: AppColors.resumePage,
        elevation: 8,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isSidebarLayout ? 0 : 22),
          child: document.sections.every((section) => section.entries.isEmpty)
              ? const Padding(
            padding: EdgeInsets.all(22),
            child: Center(
              child: Text(
                'Add details in the editor to preview your CV.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF66706E)),
              ),
            ),
          )
              : switch (layoutId) {
            'minimal' => _buildMinimal(textStyle),
            'ats_clean' => _buildMinimal(textStyle, atsClean: true),
            'classic' => _buildClassic(textStyle),
            'executive' => _buildExecutive(textStyle),
            'split_sidebar' => _buildExecutive(
              textStyle,
              splitSidebar: true,
            ),
            'timeline' => _buildMinimal(textStyle, timeline: true),
            'photo_header' => _buildModern(textStyle, photoHeader: true),
            'creator_profile' => _buildCreatorProfile(textStyle),
            _ => _buildModern(textStyle),
          },
        ),
      ),
    );
  }

  Widget _buildExecutive(
      _DocumentTextStyle style, {
        bool splitSidebar = false,
      }) {
    final personal = document.sectionOf('personal');
    final skillsSection = document.sectionOf('skills');
    final sidebarBg = splitSidebar ? style.accent : const Color(0xFFF0F4F3);
    final sidebarFg = splitSidebar
        ? _bestForeground(sidebarBg)
        : const Color(0xFF1C2423);
    final sidebarMuted = splitSidebar
        ? sidebarFg.withValues(alpha: 0.88)
        : const Color(0xFF525C5A);

    return LayoutBuilder(
      builder: (context, constraints) {
        final sidebarWidth = constraints.maxWidth * 0.36;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: sidebarWidth,
                padding: const EdgeInsets.fromLTRB(12, 20, 10, 20),
                color: sidebarBg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PersonalHeader(
                      entry: _firstEntry(personal),
                      style: style,
                      centered: false,
                      fallbackName: document.resume.title,
                      photoPath: _photoPath,
                      photoSize: 50,
                      onBackground: sidebarFg,
                      mutedOnBackground: sidebarMuted,
                      inSidebar: true,
                    ),
                    const SizedBox(height: 12),
                    _SummaryBlock(
                      entry: _firstEntry(personal),
                      style: style,
                      foregroundColor: sidebarMuted,
                    ),
                    if (skillsSection != null &&
                        skillsSection.entries.isNotEmpty)
                      _SectionContent(
                        section: skillsSection,
                        style: style,
                        headingColor: sidebarFg,
                        bodyColor: sidebarMuted,
                        ruleColor: splitSidebar
                            ? sidebarFg.withValues(alpha: 0.45)
                            : style.accent,
                        inSidebar: true,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 20, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final section in document.sections)
                        if (section.section.type.toLowerCase() != 'personal' &&
                            section.section.type.toLowerCase() != 'skills')
                          _SectionContent(
                            section: section,
                            style: style,
                            ruleUnderHeading: true,
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCreatorProfile(_DocumentTextStyle style) {
    final personal = document.sectionOf('personal');
    final entry = _firstEntry(personal);
    final softTint = style.accent.withValues(alpha: 0.12);
    final contactItems = _collectContacts(entry);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
          decoration: BoxDecoration(
            color: softTint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: style.accent.withValues(alpha: 0.28)),
          ),
          child: Column(
            children: [
              if (_photoPath?.isNotEmpty == true) ...[
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: style.accent, width: 2),
                  ),
                  child: LocalProfilePhoto(path: _photoPath!, size: 64),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                entry?.entry.title.isNotEmpty == true
                    ? entry!.entry.title
                    : document.resume.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF1C2423),
                  fontFamily: style.headingFont,
                  fontSize: style.headingSize * 1.38,
                  fontWeight: FontWeight.w700,
                  height: 1.12,
                ),
              ),
              if (entry?.entry.subtitle?.isNotEmpty == true) ...[
                const SizedBox(height: 3),
                Text(
                  entry!.entry.subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _readableAccentOnWhite(style.accent),
                    fontFamily: style.bodyFont,
                    fontSize: style.bodySize * 1.05,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (contactItems.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 3,
                  children: [
                    for (final item in contactItems)
                      Text(
                        item,
                        style: TextStyle(
                          color: const Color(0xFF414B49),
                          fontFamily: style.bodyFont,
                          fontSize: style.smallSize,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SummaryBlock(entry: entry, style: style),
        ..._buildOrderedSections(style),
      ],
    );
  }

  Widget _buildModern(_DocumentTextStyle style, {bool photoHeader = false}) {
    final personal = document.sectionOf('personal');
    final bannerFg = _bestForeground(style.accent);
    final bannerMuted = bannerFg.withValues(alpha: 0.9);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (photoHeader)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: style.accent,
              borderRadius: BorderRadius.circular(5),
            ),
            child: _PersonalHeader(
              entry: _firstEntry(personal),
              style: style,
              centered: false,
              fallbackName: document.resume.title,
              photoPath: _photoPath,
              photoSize: 48,
              inlinePhoto: true,
              onBackground: bannerFg,
              mutedOnBackground: bannerMuted,
            ),
          )
        else ...[
          Container(
            height: 6,
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            color: style.accent,
          ),
          _PersonalHeader(
            entry: _firstEntry(personal),
            style: style,
            centered: false,
            fallbackName: document.resume.title,
            photoPath: _photoPath,
            inlinePhoto: true,
          ),
        ],
        Container(
          height: 1,
          margin: const EdgeInsets.symmetric(vertical: 12),
          color: const Color(0xFFE2E7E6),
        ),
        _SummaryBlock(entry: _firstEntry(personal), style: style),
        ..._buildOrderedSections(style),
      ],
    );
  }

  Widget _buildMinimal(
      _DocumentTextStyle style, {
        bool atsClean = false,
        bool timeline = false,
      }) {
    final personal = document.sectionOf('personal');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PersonalHeader(
          entry: _firstEntry(personal),
          style: style,
          centered: false,
          fallbackName: document.resume.title,
          photoPath: _photoPath,
          inlinePhoto: true,
        ),
        Container(
          height: 1,
          margin: const EdgeInsets.symmetric(vertical: 14),
          color: const Color(0xFFE3E7E6),
        ),
        _SummaryBlock(entry: _firstEntry(personal), style: style),
        ..._buildOrderedSections(
          style,
          ruleUnderHeading: atsClean,
          timeline: timeline,
          atsClean: atsClean,
        ),
      ],
    );
  }

  Widget _buildClassic(_DocumentTextStyle style) {
    final personal = document.sectionOf('personal');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PersonalHeader(
          entry: _firstEntry(personal),
          style: style,
          centered: true,
          fallbackName: document.resume.title,
          photoPath: _photoPath,
        ),
        Container(
          height: 1.8,
          margin: const EdgeInsets.symmetric(vertical: 12),
          color: style.accent,
        ),
        _SummaryBlock(entry: _firstEntry(personal), style: style),
        for (final section in document.sections)
          if (section.section.type.toLowerCase() != 'personal')
            _SectionContent(
              section: section,
              style: style,
              ruleUnderHeading: true,
            ),
      ],
    );
  }

  ResumeEditorEntry? _firstEntry(ResumeEditorSection? section) {
    return section == null || section.entries.isEmpty
        ? null
        : section.entries.first;
  }

  String? get _photoPath {
    if (!cvTemplateSupportsPhoto(document.resume.templateId)) {
      return null;
    }
    final entry = _firstEntry(document.sectionOf('personal'))?.entry;
    return entry?.includePhoto == true ? entry?.photoPath : null;
  }

  List<Widget> _buildOrderedSections(
      _DocumentTextStyle style, {
        bool ruleUnderHeading = false,
        bool timeline = false,
        bool atsClean = false,
      }) {
    return [
      for (final section in document.sections)
        if (section.section.type.toLowerCase() != 'personal')
          _SectionContent(
            section: section,
            style: style,
            ruleUnderHeading: ruleUnderHeading || atsClean,
            timeline: timeline,
            atsClean: atsClean,
          ),
    ];
  }
}

class _PersonalHeader extends StatelessWidget {
  const _PersonalHeader({
    required this.entry,
    required this.style,
    required this.centered,
    required this.fallbackName,
    this.photoPath,
    this.photoSize = 44,
    this.inlinePhoto = false,
    this.onBackground,
    this.mutedOnBackground,
    this.inSidebar = false,
  });

  final ResumeEditorEntry? entry;
  final _DocumentTextStyle style;
  final bool centered;
  final String fallbackName;
  final String? photoPath;
  final double photoSize;
  final bool inlinePhoto;
  final Color? onBackground;
  final Color? mutedOnBackground;
  final bool inSidebar;

  @override
  Widget build(BuildContext context) {
    final alignment = centered ? TextAlign.center : TextAlign.left;
    final foreground = onBackground ?? const Color(0xFF1C2423);
    final subtitleColor =
        onBackground ?? _readableAccentOnWhite(style.accent);
    final muted = mutedOnBackground ?? const Color(0xFF555E5C);
    final contactItems = _collectContacts(entry, breakEmail: inSidebar);

    final textBlock = Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          entry?.entry.title.isNotEmpty == true
              ? entry!.entry.title
              : fallbackName,
          softWrap: true,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: alignment,
          style: TextStyle(
            color: foreground,
            fontFamily: style.headingFont,
            fontSize: inSidebar
                ? style.headingSize * 1.18
                : style.headingSize * 1.35,
            fontWeight: FontWeight.w700,
            height: 1.12,
          ),
        ),
        if (entry?.entry.subtitle?.isNotEmpty == true) ...[
          const SizedBox(height: 3),
          Text(
            entry!.entry.subtitle!,
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: alignment,
            style: TextStyle(
              color: subtitleColor,
              fontFamily: style.bodyFont,
              fontSize: style.bodySize * 1.02,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (contactItems.isNotEmpty) ...[
          const SizedBox(height: 7),
          if (inSidebar)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final contact in contactItems)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      contact,
                      softWrap: true,
                      style: TextStyle(
                        color: muted,
                        fontFamily: style.bodyFont,
                        fontSize: style.smallSize * 0.96,
                        height: 1.25,
                      ),
                    ),
                  ),
              ],
            )
          else
            Wrap(
              alignment: centered ? WrapAlignment.center : WrapAlignment.start,
              spacing: 8,
              runSpacing: 3,
              children: [
                for (final contact in contactItems)
                  Text(
                    contact,
                    softWrap: true,
                    style: TextStyle(
                      color: muted,
                      fontFamily: style.bodyFont,
                      fontSize: style.smallSize,
                    ),
                  ),
              ],
            ),
        ],
      ],
    );

    if (photoPath?.isNotEmpty == true && inlinePhoto && !centered) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalProfilePhoto(path: photoPath!, size: photoSize),
          const SizedBox(width: 10),
          Expanded(child: textBlock),
        ],
      );
    }

    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (photoPath?.isNotEmpty == true) ...[
          LocalProfilePhoto(path: photoPath!, size: photoSize),
          const SizedBox(height: 8),
        ],
        textBlock,
      ],
    );
  }
}

class _SummaryBlock extends StatelessWidget {
  const _SummaryBlock({
    required this.entry,
    required this.style,
    this.foregroundColor,
  });

  final ResumeEditorEntry? entry;
  final _DocumentTextStyle style;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final summary = entry == null
        ? ''
        : _personalValue(entry!.bullets, 'Summary:');
    if (summary.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        summary,
        style: TextStyle(
          color: foregroundColor ?? const Color(0xFF36403E),
          fontFamily: style.bodyFont,
          fontSize: style.bodySize,
          height: 1.42,
        ),
      ),
    );
  }
}

class _SectionContent extends StatelessWidget {
  const _SectionContent({
    required this.section,
    required this.style,
    this.ruleUnderHeading = false,
    this.timeline = false,
    this.atsClean = false,
    this.headingColor,
    this.bodyColor,
    this.ruleColor,
    this.inSidebar = false,
  });

  final ResumeEditorSection? section;
  final _DocumentTextStyle style;
  final bool ruleUnderHeading;
  final bool timeline;
  final bool atsClean;
  final Color? headingColor;
  final Color? bodyColor;
  final Color? ruleColor;
  final bool inSidebar;

  @override
  Widget build(BuildContext context) {
    if (section == null || section!.entries.isEmpty) {
      return const SizedBox.shrink();
    }
    final isSkills = section!.section.type.toLowerCase() == 'skills';
    final skills = section!.entries
        .map((item) => item.entry.title.trim())
        .where((title) => title.isNotEmpty)
        .toList(growable: false);
    if (isSkills && skills.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section!.section.title.toUpperCase(),
            style: TextStyle(
              color: headingColor ?? const Color(0xFF202927),
              fontFamily: style.headingFont,
              fontSize: style.sectionSize,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.45,
            ),
          ),
          if (ruleUnderHeading)
            Container(
              height: 1,
              margin: const EdgeInsets.only(top: 4, bottom: 7),
              color: ruleColor ?? const Color(0xFFAFB7B5),
            )
          else
            Container(
              width: atsClean ? double.infinity : 28,
              height: atsClean ? 1 : 2,
              margin: const EdgeInsets.only(top: 4, bottom: 7),
              color:
              ruleColor ??
                  (atsClean ? const Color(0xFFB8BEBD) : style.accent),
            ),
          if (isSkills)
            inSidebar
                ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final skill in skills)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '•  $skill',
                      style: TextStyle(
                        color: bodyColor ?? const Color(0xFF414B49),
                        fontFamily: style.bodyFont,
                        fontSize: style.smallSize,
                        height: 1.3,
                      ),
                    ),
                  ),
              ],
            )
                : Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final skill in skills)
                  Text(
                    '•  $skill',
                    style: TextStyle(
                      color: bodyColor ?? const Color(0xFF414B49),
                      fontFamily: style.bodyFont,
                      fontSize: style.bodySize,
                      height: 1.35,
                    ),
                  ),
              ],
            )
          else
            for (final item in section!.entries)
              _EntryContent(item: item, style: style, timeline: timeline),
        ],
      ),
    );
  }
}

class _EntryContent extends StatelessWidget {
  const _EntryContent({
    required this.item,
    required this.style,
    this.timeline = false,
  });

  final ResumeEditorEntry item;
  final _DocumentTextStyle style;
  final bool timeline;

  @override
  Widget build(BuildContext context) {
    final entry = item.entry;
    final dates = ResumeDateFormat.range(
      startDate: entry.startDate,
      endDate: entry.endDate,
      isCurrent: entry.isCurrent,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                entry.title,
                softWrap: true,
                style: TextStyle(
                  color: const Color(0xFF25302E),
                  fontFamily: style.bodyFont,
                  fontSize: style.bodySize,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (dates.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                dates,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: const Color(0xFF66706E),
                  fontFamily: style.bodyFont,
                  fontSize: style.smallSize,
                ),
              ),
            ],
          ],
        ),
        if (entry.subtitle?.isNotEmpty == true ||
            entry.location?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              [
                if (entry.subtitle?.isNotEmpty == true) entry.subtitle!,
                if (entry.location?.isNotEmpty == true) entry.location!,
              ].join(' · '),
              style: TextStyle(
                color: const Color(0xFF525C5A),
                fontFamily: style.bodyFont,
                fontSize: style.smallSize,
              ),
            ),
          ),
        for (final bullet in item.bullets)
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 3),
            child: Text(
              '•  ${bullet.content}',
              style: TextStyle(
                color: const Color(0xFF414B49),
                fontFamily: style.bodyFont,
                fontSize: style.smallSize,
                height: 1.32,
              ),
            ),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: timeline
          ? Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 4, right: 7),
            decoration: BoxDecoration(
              color: style.accent,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(child: content),
        ],
      )
          : content,
    );
  }
}

class _DocumentTextStyle {
  const _DocumentTextStyle({
    required this.headingFont,
    required this.bodyFont,
    required this.accent,
    required double scale,
  }) : headingSize = 15 * scale,
        sectionSize = 9.5 * scale,
        bodySize = 8.5 * scale,
        smallSize = 7.5 * scale;

  final String headingFont;
  final String bodyFont;
  final Color accent;
  final double headingSize;
  final double sectionSize;
  final double bodySize;
  final double smallSize;
}

List<String> _collectContacts(
    ResumeEditorEntry? entry, {
      bool breakEmail = false,
    }) {
  if (entry == null) {
    return const [];
  }
  final rawEmail = _personalValue(entry.bullets, 'Email:');
  final formattedEmail = breakEmail && rawEmail.length > 22
      ? rawEmail.replaceFirst('@', '\n@')
      : rawEmail;
  return <String>[
    if (entry.entry.location?.trim().isNotEmpty == true)
      entry.entry.location!.trim(),
    if (formattedEmail.isNotEmpty) formattedEmail,
    _personalValue(entry.bullets, 'Phone:'),
    for (final label in professionalLinkLabels)
      _personalValue(entry.bullets, '$label:'),
  ].where((value) => value.isNotEmpty).toList(growable: false);
}

String _personalValue(List<Bullet> bullets, String label) {
  final lowerLabel = label.toLowerCase();
  for (final bullet in bullets) {
    if (bullet.content.toLowerCase().startsWith(lowerLabel)) {
      return bullet.content.substring(label.length).trim();
    }
  }
  return '';
}

Color _parseAccentColor(String value) {
  final hex = value.startsWith('#') ? value.substring(1) : value;
  if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(hex)) {
    return AppColors.primary;
  }
  return Color(int.parse('FF$hex', radix: 16));
}

double _relativeLuminance(Color color) {
  double linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(color.r) +
      0.7152 * linearize(color.g) +
      0.0722 * linearize(color.b);
}

double _contrastRatio(double lumA, double lumB) {
  final lighter = math.max(lumA, lumB);
  final darker = math.min(lumA, lumB);
  return (lighter + 0.05) / (darker + 0.05);
}

Color _bestForeground(Color background) {
  final bgLum = _relativeLuminance(background);
  final whiteContrast = _contrastRatio(1.0, bgLum);
  final darkContrast = _contrastRatio(
    bgLum,
    _relativeLuminance(const Color(0xFF101818)),
  );
  return whiteContrast >= darkContrast ? Colors.white : const Color(0xFF101818);
}

Color _readableAccentOnWhite(Color accent) {
  final lum = _relativeLuminance(accent);
  return _contrastRatio(1.0, lum) >= 3.2
      ? accent
      : HSLColor.fromColor(accent).withLightness(0.32).toColor();
}