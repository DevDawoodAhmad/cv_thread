import '../../templates/photo_frame.dart';
import '../../templates/studio_styles.dart';
import 'studio_pdf_templates.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/app_config.dart';
import '../../../domain/models/bullet.dart';
import '../../../domain/models/entry.dart';
import '../../../domain/models/link_brand.dart';
import '../../../domain/models/personal_details.dart';
import '../../../domain/models/resume.dart';
import '../../../domain/models/resume_date_format.dart';
import '../../../domain/models/resume_editor_data.dart';
import '../../../features/editor/services/local_photo_store.dart';
import '../../../features/templates/template_catalog.dart';

class ResumePdfGenerator {
  const ResumePdfGenerator({this.useBundledFonts = true});

  /// Tests turn this off to read the PDF text: embedded fonts store glyph
  /// numbers, while the built-in fonts store plain characters.
  final bool useBundledFonts;

  static const double _sidebarColumnWidth = 172;
  static const double _sidebarOuterWidth = 200;

  // These are set immediately before the synchronous page layout.
  static double _scale = 1;
  static double _lineGap = 0;
  static double _sectionSpacing = 1;
  static bool _unicodeFonts = false;
  static Map<String, pw.Font> _iconFonts = const {};

  /// Font files are read once. Rereading them on every template or style
  /// change made the preview slower.
  static final Map<String, Future<ByteData>> _fontData = {};

  static String sanitizeFilename(String title) {
    var withoutExtension = title.trim();
    while (RegExp(
      r'\.(pdf|docx)$',
      caseSensitive: false,
    ).hasMatch(withoutExtension)) {
      withoutExtension = withoutExtension.replaceFirst(
        RegExp(r'\.(pdf|docx)$', caseSensitive: false),
        '',
      );
    }
    var filename = withoutExtension
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[. ]+$'), '')
        .replaceAll(RegExp(r'^[. ]+'), '');
    if (filename.isEmpty) {
      filename = 'resume';
    }
    if (RegExp(
      r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$',
      caseSensitive: false,
    ).hasMatch(filename)) {
      filename = 'resume_$filename';
    }
    return filename.length > 80 ? filename.substring(0, 80) : filename;
  }

  Future<Uint8List> buildPdf(
      ResumeEditorData document, {
        double textScale = 1,
      }) async {
    final output = document.forOutput;
    final personal = output.sectionOf('personal');
    final personalEntry = personal == null || personal.entries.isEmpty
        ? null
        : personal.entries.first;
    final profileEntry = personalEntry?.entry;
    final profilePhoto =
    profileEntry != null &&
        profileEntry.includePhoto &&
        cvTemplateSupportsPhoto(output.resume.templateId) &&
        profileEntry.photoPath?.trim().isNotEmpty == true
        ? await LocalPhotoStore.read(profileEntry.photoPath!)
        : null;

    final pdf = pw.Document(
      title: output.resume.title,
      author: AppConfig.appName,
    );

    final layout = output.resume.layout;
    final iconFonts = <String, pw.Font>{};
    if (useBundledFonts && layout.linksAsNames) {
      for (final (family, file) in const [
        ('FaBrands', 'fa-brands-400'),
        ('FaSolid', 'fa-solid-900'),
      ]) {
        iconFonts[family] = pw.Font.ttf(await _asset('assets/fonts/$file.ttf'));
      }
    }

    final style = cvTemplateLayoutId(output.resume.templateId).toLowerCase();
    final isSidebarLayout = style == 'executive' || style == 'split_sidebar';
    final isSplitSidebar = style == 'split_sidebar';

    final accent = _parseAccent(output.resume.accentColor);
    final bodyFont =
        await _loadBundledFont(output.resume.bodyFont, bold: false) ??
            pw.Font.helvetica();
    final bodyBold =
        await _loadBundledFont(output.resume.bodyFont, bold: true) ??
            pw.Font.helveticaBold();
    final headingFont =
        await _loadBundledFont(output.resume.headingFont, bold: true) ??
            (_usesSerifHeading(output.resume.headingFont)
                ? pw.Font.timesBold()
                : pw.Font.helveticaBold());

    final studio = studioStyles[style];
    if (studio != null) {
      final photoSize = await PhotoSize.load(output.resume.id);
      pdf.addPage(studioPage(output, studio,
          body: bodyFont, bold: bodyBold, heading: headingFont,
          photo: profilePhoto, size: photoSize, scale: textScale));
      return pdf.save();
    }

    final sidebarBg = isSplitSidebar ? accent : PdfColor.fromInt(0xFFF0F4F3);

    final pageTheme = pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      // The sidebar's left edge stays put so it lines up with its background.
      margin: isSidebarLayout
          ? pw.EdgeInsets.fromLTRB(
        18,
        30 * layout.pageMargin,
        32 * layout.pageMargin,
        34 * layout.pageMargin,
      )
          : pw.EdgeInsets.fromLTRB(
        40 * layout.pageMargin,
        34 * layout.pageMargin,
        40 * layout.pageMargin,
        38 * layout.pageMargin,
      ),
      theme: pw.ThemeData.withFont(base: bodyFont, bold: bodyBold),
      buildBackground: isSidebarLayout
          ? (_) => pw.FullPage(
        ignoreMargins: true,
        child: pw.Align(
          alignment: pw.Alignment.centerLeft,
          child: pw.Container(
            width: _sidebarOuterWidth,
            height: PdfPageFormat.a4.height,
            color: sidebarBg,
          ),
        ),
      )
          : null,
    );

    _scale = textScale * layout.textScale;
    _lineGap = layout.lineGap;
    _sectionSpacing = layout.sectionSpacing;
    _iconFonts = iconFonts;
    _unicodeFonts = bodyFont is pw.TtfFont &&
        bodyBold is pw.TtfFont &&
        headingFont is pw.TtfFont;

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        footer: !layout.showPageNumbers
            ? null
            : (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber}',
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 7.5 * _scale,
              color: PdfColors.grey600,
            ),
          ),
        ),
        build: (context) => isSidebarLayout
            ? _buildSidebarPageContent(
          output,
          personalEntry,
          accent: accent,
          sidebarBg: sidebarBg,
          isSplitSidebar: isSplitSidebar,
          bodyFont: bodyFont,
          bodyBold: bodyBold,
          headingFont: headingFont,
          profilePhoto: profilePhoto,
        )
            : _buildSingleColumnContent(
          output,
          personalEntry,
          style: style,
          accent: accent,
          bodyFont: bodyFont,
          bodyBold: bodyBold,
          headingFont: headingFont,
          profilePhoto: profilePhoto,
        ),
      ),
    );
    return pdf.save();
  }

  List<pw.Widget> _buildSidebarPageContent(
      ResumeEditorData document,
      ResumeEditorEntry? personalEntry, {
        required PdfColor accent,
        required PdfColor sidebarBg,
        required bool isSplitSidebar,
        required pw.Font bodyFont,
        required pw.Font bodyBold,
        required pw.Font headingFont,
        required Uint8List? profilePhoto,
      }) {
    final sidebarFg = isSplitSidebar
        ? _onColor(sidebarBg)
        : PdfColor.fromInt(0xFF1C2423);
    final sidebarMuted = isSplitSidebar
        ? (sidebarFg == PdfColors.white
        ? PdfColor.fromInt(0xFFE6F2F0)
        : PdfColor.fromInt(0xFF202927))
        : PdfColor.fromInt(0xFF525C5A);

    final name = personalEntry?.entry.title.trim() ?? '';
    final headline = personalEntry?.entry.subtitle?.trim() ?? '';
    final summary = personalEntry == null
        ? null
        : _personalValue(personalEntry.bullets, 'Summary:');
    final contacts = _collectContacts(
      personalEntry,
      document.resume,
      breakEmail: true,
    );
    final skillsSection = document.sectionOf('skills');
    final skills = skillsSection == null || !skillsSection.section.isVisible
        ? const <String>[]
        : skillsSection.entries
        .map((item) => item.entry.title.trim())
        .where((title) => title.isNotEmpty)
        .toList(growable: false);

    final sidebarWidgets = <pw.Widget>[
      if (profilePhoto != null) ...[
        pw.ClipOval(
          child: pw.Image(
            pw.MemoryImage(profilePhoto),
            width: 56 * document.resume.layout.photoScale,
            height: 56 * document.resume.layout.photoScale,
            fit: pw.BoxFit.cover,
          ),
        ),
        pw.SizedBox(height: 10),
      ],
      pw.Text(
        _safePdfText(name.isEmpty ? document.resume.title : name),
        style: pw.TextStyle(
          font: headingFont,
          fontSize: 17 * _scale,
          color: sidebarFg,
        ),
      ),
      if (headline.isNotEmpty) ...[
        pw.SizedBox(height: 3),
        pw.Text(
          _safePdfText(headline),
          style: pw.TextStyle(
            font: bodyBold,
            fontSize: 9 * _scale,
            color: isSplitSidebar ? sidebarMuted : _readableAccent(accent),
          ),
        ),
      ],
      if (contacts.isNotEmpty) ...[
        pw.SizedBox(height: 10),
        for (final contact in contacts)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3.5),
            child: _contactLine(
              [contact],
              pw.TextStyle(
                font: bodyFont,
                fontSize: 7.5 * _scale,
                color: sidebarMuted,
                lineSpacing: 1.4 + _lineGap,
              ),
            ),
          ),
      ],
      if (skills.isNotEmpty) ...[
        pw.SizedBox(height: 14 * _sectionSpacing),
        pw.Text(
          _safePdfText(skillsSection!.section.title.toUpperCase()),
          style: pw.TextStyle(
            font: headingFont,
            fontSize: 9.5 * _scale,
            color: sidebarFg,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Container(
          height: 0.8,
          color: isSplitSidebar ? sidebarMuted : accent,
        ),
        pw.SizedBox(height: 6),
        for (final skill in skills)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Text(
              '-  ${_safePdfText(skill)}',
              style: pw.TextStyle(
                font: bodyFont,
                fontSize: 8 * _scale,
                color: sidebarMuted,
                lineSpacing: _lineGap,
              ),
            ),
          ),
      ],
    ];

    // The summary reads best at the top of the wide column.
    final mainWidgets = <pw.Widget>[
      if (summary != null && summary.isNotEmpty) ...[
        _buildSectionHeading(
          'Profile',
          accent: accent,
          headingFont: headingFont,
          minimal: false,
          classic: false,
        ),
        pw.Text(
          _safePdfText(summary),
          style: pw.TextStyle(
            font: bodyFont,
            fontSize: 9 * _scale,
            color: PdfColors.grey800,
            lineSpacing: 2 + _lineGap,
          ),
        ),
      ],
    ];
    for (final section in document.sections) {
      final type = section.section.type.toLowerCase();
      if (!section.section.isVisible ||
          type == 'personal' ||
          type == 'skills' ||
          section.entries.isEmpty) {
        continue;
      }
      mainWidgets.add(
        _buildSectionHeading(
          section.section.title,
          accent: accent,
          headingFont: headingFont,
          minimal: false,
          classic: false,
        ),
      );
      for (final item in section.entries) {
        mainWidgets.addAll(
          _buildEntry(
            item.entry,
            item.bullets,
            bodyFont: bodyFont,
            bodyBold: bodyBold,
            minimal: false,
            timeline: false,
            accent: accent,
          ),
        );
      }
    }

    return [
      pw.Partitions(
        children: [
          pw.Partition(
            width: _sidebarColumnWidth,
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(right: 12),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: sidebarWidgets,
              ),
            ),
          ),
          pw.Partition(width: 22, child: pw.SizedBox(width: 22)),
          pw.Partition(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: mainWidgets,
            ),
          ),
        ],
      ),
    ];
  }

  List<pw.Widget> _buildSingleColumnContent(
      ResumeEditorData document,
      ResumeEditorEntry? firstPersonalEntry, {
        required String style,
        required PdfColor accent,
        required pw.Font bodyFont,
        required pw.Font bodyBold,
        required pw.Font headingFont,
        required Uint8List? profilePhoto,
      }) {
    final content = <pw.Widget>[
      _buildHeader(
        document,
        firstPersonalEntry,
        style: style,
        accent: accent,
        bodyFont: bodyFont,
        headingFont: headingFont,
        profilePhoto: profilePhoto,
      ),
      if (firstPersonalEntry != null)
        ..._buildPersonalRemainder(firstPersonalEntry, bodyFont),
    ];

    for (final section in document.sections) {
      if (!section.section.isVisible ||
          section.section.type.toLowerCase() == 'personal' ||
          section.entries.isEmpty ||
          (section.section.type.toLowerCase() == 'skills' &&
              section.entries.every(
                    (item) => item.entry.title.trim().isEmpty,
              ))) {
        continue;
      }
      content.add(
        _buildSectionHeading(
          section.section.title,
          accent: accent,
          headingFont: headingFont,
          minimal:
          style == 'minimal' || style == 'ats_clean' || style == 'timeline',
          classic: style == 'classic',
        ),
      );
      if (section.section.type.toLowerCase() == 'skills') {
        content.add(
          _buildSkillsTable(
            section.entries
                .map((item) => item.entry.title.trim())
                .where((title) => title.isNotEmpty)
                .toList(growable: false),
            bodyFont,
          ),
        );
        continue;
      }

      for (final item in section.entries) {
        content.addAll(
          _buildEntry(
            item.entry,
            item.bullets,
            bodyFont: bodyFont,
            bodyBold: bodyBold,
            minimal:
            style == 'minimal' ||
                style == 'ats_clean' ||
                style == 'timeline',
            timeline: style == 'timeline',
            accent: accent,
          ),
        );
      }
    }

    return content;
  }

  pw.Widget _buildSkillsTable(List<String> skills, pw.Font bodyFont) {
    final rows = <pw.TableRow>[];
    for (var index = 0; index < skills.length; index += 2) {
      rows.add(
        pw.TableRow(
          children: [
            for (var column = 0; column < 2; column++)
              pw.Padding(
                padding: const pw.EdgeInsets.only(right: 10, bottom: 3),
                child: pw.Text(
                  index + column < skills.length
                      ? '-  ${_safePdfText(skills[index + column])}'
                      : '',
                  style: pw.TextStyle(
                    font: bodyFont,
                    fontSize: 8.5 * _scale,
                    lineSpacing: _lineGap,
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(1)},
      children: rows,
    );
  }

  pw.Widget _buildHeader(
      ResumeEditorData document,
      ResumeEditorEntry? personalEntry, {
        required String style,
        required PdfColor accent,
        required pw.Font bodyFont,
        required pw.Font headingFont,
        required Uint8List? profilePhoto,
      }) {
    final name = personalEntry?.entry.title.trim() ?? '';
    final headline = personalEntry?.entry.subtitle?.trim() ?? '';
    final contactDetails = _collectContacts(personalEntry, document.resume);
    final summary = personalEntry == null
        ? null
        : _personalValue(personalEntry.bullets, 'Summary:');

    final isMinimal =
        style == 'minimal' || style == 'ats_clean' || style == 'timeline';
    final isPhotoHeader = style == 'photo_header';
    final isClassic = style == 'classic';
    final isCreatorProfile = style == 'creator_profile';

    if (isCreatorProfile) {
      final softTint = _blendWithWhite(accent, 0.10);
      final borderTint = _blendWithWhite(accent, 0.30);
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: pw.BoxDecoration(
              color: softTint,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: borderTint, width: 0.8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (profilePhoto != null) ...[
                  pw.Container(
                    padding: const pw.EdgeInsets.all(2),
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(color: accent, width: 1.5),
                    ),
                    child: pw.ClipOval(
                      child: pw.Image(
                        pw.MemoryImage(profilePhoto),
                        width: 58 * document.resume.layout.photoScale,
                        height: 58 * document.resume.layout.photoScale,
                        fit: pw.BoxFit.cover,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 8),
                ],
                pw.Text(
                  _safePdfText(name.isEmpty ? document.resume.title : name),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    font: headingFont,
                    fontSize: 22 * _scale,
                    color: PdfColor.fromInt(0xFF1C2423),
                  ),
                ),
                if (headline.isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    _safePdfText(headline),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      font: bodyFont,
                      fontSize: 10.5 * _scale,
                      color: _readableAccent(accent),
                    ),
                  ),
                ],
                if (contactDetails.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  _contactLine(
                    contactDetails,
                    pw.TextStyle(
                      font: bodyFont,
                      fontSize: 8.5 * _scale,
                      color: PdfColor.fromInt(0xFF414B49),
                      lineSpacing: _lineGap,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          if (summary != null && summary.isNotEmpty) ...[
            pw.SizedBox(height: 10 * _sectionSpacing),
            pw.Text(
              _safePdfText(summary),
              style: pw.TextStyle(
                font: bodyFont,
                fontSize: 9 * _scale,
                color: PdfColor.fromInt(0xFF36403E),
                lineSpacing: 2 + _lineGap,
              ),
            ),
          ],
          pw.SizedBox(height: 6),
        ],
      );
    }

    final bannerFg = isPhotoHeader ? _onColor(accent) : PdfColors.black;
    final bannerMuted = isPhotoHeader
        ? (bannerFg == PdfColors.white
        ? PdfColor.fromInt(0xFFE6F2F0)
        : PdfColor.fromInt(0xFF202927))
        : PdfColors.grey800;

    final headerText = pw.Column(
      crossAxisAlignment: isClassic
          ? pw.CrossAxisAlignment.center
          : pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          _safePdfText(name.isEmpty ? document.resume.title : name),
          textAlign: isClassic ? pw.TextAlign.center : pw.TextAlign.left,
          style: pw.TextStyle(
            font: headingFont,
            fontSize: 22 * _scale,
            color: bannerFg,
          ),
        ),
        if (headline.isNotEmpty) ...[
          pw.SizedBox(height: 3),
          pw.Text(
            _safePdfText(headline),
            textAlign: isClassic ? pw.TextAlign.center : pw.TextAlign.left,
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 10.5 * _scale,
              color: isPhotoHeader ? bannerFg : _readableAccent(accent),
            ),
          ),
        ],
        if (contactDetails.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          _contactLine(
            contactDetails,
            pw.TextStyle(
              font: bodyFont,
              fontSize: 8.5 * _scale,
              color: bannerMuted,
              lineSpacing: _lineGap,
            ),
            textAlign: isClassic ? pw.TextAlign.center : pw.TextAlign.left,
          ),
        ],
      ],
    );

    final photo = profilePhoto == null
        ? null
        : pw.ClipOval(
      child: pw.Image(
        pw.MemoryImage(profilePhoto),
        width: 48 * document.resume.layout.photoScale,
        height: 48 * document.resume.layout.photoScale,
        fit: pw.BoxFit.cover,
      ),
    );

    final withPhoto = photo == null
        ? headerText
        : isClassic
        ? pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [photo, pw.SizedBox(height: 8), headerText],
    )
        : pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        photo,
        pw.SizedBox(width: 12),
        pw.Expanded(child: headerText),
      ],
    );

    final summaryWidget = summary != null && summary.isNotEmpty
        ? pw.Padding(
      padding: pw.EdgeInsets.only(top: 10 * _sectionSpacing),
      child: pw.Text(
        _safePdfText(summary),
        style: pw.TextStyle(
          font: bodyFont,
          fontSize: 9 * _scale,
          color: PdfColor.fromInt(0xFF36403E),
          lineSpacing: 2 + _lineGap,
        ),
      ),
    )
        : null;

    if (isMinimal) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            withPhoto,
            pw.SizedBox(height: 10),
            pw.Container(height: 0.7, color: PdfColor.fromInt(0xFFD5DCDB)),
            if (summaryWidget != null) summaryWidget,
          ],
        ),
      );
    }
    if (isClassic) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            withPhoto,
            pw.SizedBox(height: 9),
            pw.Container(height: 1.5, color: accent),
            if (summaryWidget != null) summaryWidget,
          ],
        ),
      );
    }
    if (isPhotoHeader) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: withPhoto,
          ),
          if (summaryWidget != null) summaryWidget,
          pw.SizedBox(height: 6),
        ],
      );
    }
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(height: 4.5, color: accent),
          pw.SizedBox(height: 10),
          withPhoto,
          if (summaryWidget != null) summaryWidget,
        ],
      ),
    );
  }

  List<pw.Widget> _buildPersonalRemainder(
      ResumeEditorEntry personalEntry,
      pw.Font bodyFont,
      ) {
    final excludedPrefixes = <String>[
      'email:',
      'phone:',
      'summary:',
      for (final label in professionalLinkLabels) '${label.toLowerCase()}:',
    ];
    final extras = personalEntry.bullets.where((bullet) {
      final content = bullet.content.toLowerCase();
      return !excludedPrefixes.any(content.startsWith);
    }).toList();
    return [
      for (final bullet in extras)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            _safePdfText(bullet.content),
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 9 * _scale,
              lineSpacing: _lineGap,
            ),
          ),
        ),
    ];
  }

  pw.Widget _buildSectionHeading(
      String title, {
        required PdfColor accent,
        required pw.Font headingFont,
        required bool minimal,
        required bool classic,
      }) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: 12 * _sectionSpacing, bottom: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            _safePdfText(title.toUpperCase()),
            style: pw.TextStyle(
              font: headingFont,
              fontSize: 10.5 * _scale,
              color: PdfColor.fromInt(0xFF202927),
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Container(
            height: minimal
                ? 0.5
                : classic
                ? 0.7
                : 1,
            color: accent,
          ),
        ],
      ),
    );
  }

  List<pw.Widget> _buildEntry(
      Entry entry,
      List<Bullet> bullets, {
        required pw.Font bodyFont,
        required pw.Font bodyBold,
        required bool minimal,
        required bool timeline,
        required PdfColor accent,
      }) {
    final dates = ResumeDateFormat.range(
      startDate: entry.startDate,
      endDate: entry.endDate,
      isCurrent: entry.isCurrent,
    );
    final subtitle = [
      if (entry.subtitle?.trim().isNotEmpty == true) entry.subtitle!.trim(),
      if (entry.location?.trim().isNotEmpty == true) entry.location!.trim(),
    ].join('  ·  ');

    final content = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4, bottom: 2),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Text(
                  _safePdfText(entry.title),
                  style: pw.TextStyle(font: bodyBold, fontSize: 9.5 * _scale),
                ),
              ),
              if (dates.isNotEmpty)
                pw.SizedBox(
                  width: 112,
                  child: pw.Text(
                    _safePdfText(dates),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      font: bodyFont,
                      fontSize: 8 * _scale,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (subtitle.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text(
              _safePdfText(subtitle),
              style: pw.TextStyle(
                font: bodyFont,
                fontSize: 8.5 * _scale,
                color: PdfColors.grey700,
              ),
            ),
          ),
        for (final bullet in bullets)
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 8, bottom: 3),
            child: pw.Text(
              '-  ${_safePdfText(bullet.content)}',
              style: pw.TextStyle(
                font: bodyFont,
                fontSize: 8.5 * _scale,
                lineSpacing: (minimal ? 2 : 1.2) + _lineGap,
                color: PdfColors.grey800,
              ),
            ),
          ),
      ],
    );

    if (!timeline) {
      return [content];
    }
    return [
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 4, bottom: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 6,
              height: 6,
              margin: const pw.EdgeInsets.only(top: 5, right: 7),
              decoration: pw.BoxDecoration(
                color: accent,
                shape: pw.BoxShape.circle,
              ),
            ),
            pw.Expanded(child: content),
          ],
        ),
      ),
    ];
  }

  List<_Contact> _collectContacts(
      ResumeEditorEntry? personalEntry,
      Resume resume, {
        bool breakEmail = false,
      }) {
    if (personalEntry == null) {
      return const [];
    }
    final layout = resume.layout;
    final location = personalEntry.entry.location?.trim() ?? '';
    final email = _personalValue(personalEntry.bullets, 'Email:') ?? '';
    final contacts = <_Contact>[
      if (location.isNotEmpty) _Contact(location),
      if (email.isNotEmpty)
        _Contact(
          breakEmail && email.length > 22
              ? email.replaceFirst('@', '\n@')
              : email,
          url: email.contains('@') ? 'mailto:$email' : null,
        ),
    ];
    for (final bullet in personalEntry.bullets) {
      for (final label in ['Phone', ...professionalLinkLabels]) {
        final prefix = '${label.toLowerCase()}:';
        if (!bullet.content.toLowerCase().startsWith(prefix)) {
          continue;
        }
        final value = bullet.content.substring(prefix.length).trim();
        if (value.isEmpty) {
          continue;
        }
        final address = label == 'Phone' ? null : LinkBrand.webAddress(value);
        if (address == null) {
          contacts.add(_Contact(value));
          continue;
        }
        final brand = LinkBrand.of(label, value);
        final custom = layout.linkNames[label]?.trim() ?? '';
        contacts.add(
          _Contact(
            !layout.linksAsNames
                ? value
                : custom.isNotEmpty
                ? custom
                : brand.name,
            url: address.toString(),
            brand: layout.linksAsNames ? brand : null,
          ),
        );
      }
    }
    return contacts;
  }

  /// One line of contact details. Web and email addresses are clickable in
  /// the PDF.
  pw.Widget _contactLine(
      List<_Contact> contacts,
      pw.TextStyle style, {
        pw.TextAlign textAlign = pw.TextAlign.left,
      }) {
    final spans = <pw.InlineSpan>[];
    for (final contact in contacts) {
      if (spans.isNotEmpty) {
        spans.add(pw.TextSpan(text: _safePdfText('  ·  ')));
      }
      final link = contact.url == null
          ? null
          : pw.AnnotationUrl(contact.url!);
      final brand = contact.brand;
      final iconFont = brand == null ? null : _iconFonts[brand.icon.fontFamily];
      if (brand != null && iconFont != null) {
        spans.add(
          pw.TextSpan(
            // Not passed through _safePdfText: icons are private-use glyphs.
            text: String.fromCharCode(brand.icon.codePoint),
            style: pw.TextStyle(font: iconFont),
            annotation: link,
          ),
        );
        spans.add(const pw.TextSpan(text: ' '));
      }
      spans.add(
        pw.TextSpan(text: _safePdfText(contact.text), annotation: link),
      );
    }
    return pw.RichText(
      textAlign: textAlign,
      text: pw.TextSpan(style: style, children: spans),
    );
  }

  String? _personalValue(List<Bullet> bullets, String label) {
    for (final bullet in bullets) {
      if (bullet.content.toLowerCase().startsWith(label.toLowerCase())) {
        return bullet.content.substring(label.length).trim();
      }
    }
    return null;
  }

  Future<pw.Font?> _loadBundledFont(String family, {required bool bold}) async {
    if (!useBundledFonts) {
      return null;
    }
    final asset = switch (family) {
      'Plus Jakarta Sans' =>
      bold
          ? 'assets/fonts/PlusJakartaSans-Bold.ttf'
          : 'assets/fonts/PlusJakartaSans-Regular.ttf',
      'Inter' =>
      bold ? 'assets/fonts/Inter-Bold.ttf' : 'assets/fonts/Inter-Regular.ttf',
      'DM Sans' =>
      bold
          ? 'assets/fonts/DMSans-Bold.ttf'
          : 'assets/fonts/DMSans-Regular.ttf',
      'Roboto' =>
      bold
          ? 'assets/fonts/Roboto-Bold.ttf'
          : 'assets/fonts/Roboto-Regular.ttf',
      'Source Sans' =>
      bold
          ? 'assets/fonts/SourceSans3-Bold.ttf'
          : 'assets/fonts/SourceSans3-Regular.ttf',
      'Lora' =>
      bold ? 'assets/fonts/Lora-Bold.ttf' : 'assets/fonts/Lora-Regular.ttf',
      'Playfair Display' =>
      bold
          ? 'assets/fonts/PlayfairDisplay-Bold.ttf'
          : 'assets/fonts/PlayfairDisplay-Regular.ttf',
      _ => null,
    };
    if (asset == null) {
      return null;
    }
    try {
      return pw.Font.ttf(await _asset(asset));
    } catch (_) {
      return null;
    }
  }

  Future<ByteData> _asset(String path) async {
    try {
      return await (_fontData[path] ??= rootBundle.load(path));
    } catch (_) {
      _fontData.remove(path);
      rethrow;
    }
  }

  bool _usesSerifHeading(String headingFont) {
    final normalized = headingFont.toLowerCase();
    return normalized.contains('lora') || normalized.contains('playfair');
  }

  String _safePdfText(String text) {
    if (_unicodeFonts) {
      return text.replaceAll(RegExp(r'[\x00-\x09\x0B-\x1F]'), ' ');
    }
    final output = StringBuffer();
    for (final rune in text.runes) {
      switch (rune) {
        case 0x2018:
        case 0x2019:
          output.write("'");
        case 0x201C:
        case 0x201D:
          output.write('"');
        case 0x2013:
        case 0x2014:
          output.write('-');
        case 0x2022:
          output.write('-');
        case 0x00B7:
          output.write('|');
        default:
          if (rune >= 0x20 && rune <= 0xFF && (rune < 0x80 || rune > 0x9F)) {
            output.writeCharCode(rune);
          } else if (rune == 0x09 || rune == 0x0A || rune == 0x0D) {
            output.write(rune == 0x0A ? '\n' : ' ');
          } else {
            output.write('?');
          }
      }
    }
    return output.toString();
  }

  PdfColor _parseAccent(String value) {
    final hex = value.startsWith('#') ? value.substring(1) : value;
    if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(hex)) {
      return PdfColor(0x0E / 255, 0x94 / 255, 0x88 / 255);
    }
    final red = int.parse(hex.substring(0, 2), radix: 16);
    final green = int.parse(hex.substring(2, 4), radix: 16);
    final blue = int.parse(hex.substring(4, 6), radix: 16);
    return PdfColor(red / 255, green / 255, blue / 255);
  }

  double _relativeLuminance(PdfColor color) {
    double linearize(double channel) {
      return channel <= 0.03928
          ? channel / 12.92
          : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * linearize(color.red) +
        0.7152 * linearize(color.green) +
        0.0722 * linearize(color.blue);
  }

  double _contrastRatio(double a, double b) {
    final lighter = math.max(a, b);
    final darker = math.min(a, b);
    return (lighter + 0.05) / (darker + 0.05);
  }

  PdfColor _onColor(PdfColor bg) {
    final bgLum = _relativeLuminance(bg);
    final whiteContrast = _contrastRatio(1.0, bgLum);
    final darkContrast = _contrastRatio(
      bgLum,
      _relativeLuminance(PdfColor.fromInt(0xFF101818)),
    );
    return whiteContrast >= darkContrast
        ? PdfColors.white
        : PdfColor.fromInt(0xFF101818);
  }

  PdfColor _readableAccent(PdfColor accent) {
    return _contrastRatio(1.0, _relativeLuminance(accent)) >= 3.2
        ? accent
        : PdfColor.fromInt(0xFF1C2423);
  }

  PdfColor _blendWithWhite(PdfColor color, double opacity) {
    return PdfColor(
      color.red * opacity + (1 - opacity),
      color.green * opacity + (1 - opacity),
      color.blue * opacity + (1 - opacity),
    );
  }
}

class _Contact {
  const _Contact(this.text, {this.url, this.brand});

  final String text;
  final String? url;
  final LinkBrand? brand;
}