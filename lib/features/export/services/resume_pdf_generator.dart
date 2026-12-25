import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/app_config.dart';
import '../../../domain/models/bullet.dart';
import '../../../domain/models/entry.dart';
import '../../../domain/models/personal_details.dart';
import '../../../domain/models/resume_date_format.dart';
import '../../../domain/models/resume_editor_data.dart';
import '../../../features/editor/services/local_photo_store.dart';
import '../../../features/templates/template_catalog.dart';

class ResumePdfGenerator {
  const ResumePdfGenerator();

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

  Future<Uint8List> buildPdf(ResumeEditorData document) async {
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
      title: _safePdfText(output.resume.title),
      author: AppConfig.appName,
    );
    final accent = _parseAccent(output.resume.accentColor);
    final bodyFont = pw.Font.helvetica();
    final bodyBold = pw.Font.helveticaBold();
    final serifHeading = _usesSerifHeading(document.resume.headingFont);
    final headingFont = serifHeading
        ? pw.Font.timesBold()
        : pw.Font.helveticaBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 38, 42, 42),
        theme: pw.ThemeData.withFont(base: bodyFont, bold: bodyBold),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber}',
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 8,
              color: PdfColors.grey,
            ),
          ),
        ),
        build: (context) => _buildPageContent(
          output,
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

  List<pw.Widget> _buildPageContent(
    ResumeEditorData document, {
    required PdfColor accent,
    required pw.Font bodyFont,
    required pw.Font bodyBold,
    required pw.Font headingFont,
    required Uint8List? profilePhoto,
  }) {
    final personal = document.sectionOf('personal');
    final firstPersonalEntry = personal == null || personal.entries.isEmpty
        ? null
        : personal.entries.first;
    final style = cvTemplateLayoutId(document.resume.templateId).toLowerCase();
    final content = <pw.Widget>[
      _buildHeader(
        document,
        firstPersonalEntry,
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
                      ? '- ${_safePdfText(skills[index + column])}'
                      : '',
                  style: pw.TextStyle(font: bodyFont, fontSize: 8),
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
    required PdfColor accent,
    required pw.Font bodyFont,
    required pw.Font headingFont,
    required Uint8List? profilePhoto,
  }) {
    final name = personalEntry?.entry.title.trim() ?? '';
    final headline = personalEntry?.entry.subtitle?.trim() ?? '';
    final location = personalEntry?.entry.location?.trim() ?? '';
    final contactDetails = <String>[
      if (location.isNotEmpty) location,
      if (personalEntry != null)
        ..._personalValues(personalEntry.bullets, [
          'Email:',
          'Phone:',
          for (final label in professionalLinkLabels) '$label:',
        ]),
    ];
    final summary = personalEntry == null
        ? null
        : _personalValue(personalEntry.bullets, 'Summary:');
    final style = cvTemplateLayoutId(document.resume.templateId).toLowerCase();
    final isMinimal =
        style == 'minimal' || style == 'ats_clean' || style == 'timeline';
    final isExecutive = style == 'executive' || style == 'split_sidebar';
    final isPhotoHeader = style == 'photo_header';
    final isClassic = style == 'classic';
    final photoHeaderTextColor = _isDarkAccentColor(document.resume.accentColor)
        ? PdfColors.white
        : PdfColors.black;
    final titleColor = isPhotoHeader ? photoHeaderTextColor : PdfColors.black;
    final secondaryColor = isPhotoHeader
        ? photoHeaderTextColor
        : PdfColors.grey800;
    final header = pw.Column(
      crossAxisAlignment: isClassic
          ? pw.CrossAxisAlignment.center
          : pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          _safePdfText(name.isEmpty ? document.resume.title : name),
          textAlign: isClassic ? pw.TextAlign.center : pw.TextAlign.left,
          style: pw.TextStyle(
            font: headingFont,
            fontSize: 23,
            color: titleColor,
          ),
        ),
        if (headline.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            _safePdfText(headline),
            textAlign: isClassic ? pw.TextAlign.center : pw.TextAlign.left,
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 11,
              color: titleColor,
            ),
          ),
        ],
        if (contactDetails.isNotEmpty) ...[
          pw.SizedBox(height: 7),
          pw.Text(
            _safePdfText(contactDetails.join('  |  ')),
            textAlign: isClassic ? pw.TextAlign.center : pw.TextAlign.left,
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 9,
              color: secondaryColor,
            ),
          ),
        ],
        if (summary != null && summary.isNotEmpty) ...[
          pw.SizedBox(height: 10),
          pw.Text(
            _safePdfText(summary),
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 9,
              color: secondaryColor,
              lineSpacing: 2,
            ),
          ),
        ],
      ],
    );

    final photo = profilePhoto == null
        ? null
        : pw.ClipRRect(
            horizontalRadius: 2,
            verticalRadius: 2,
            child: pw.Image(
              pw.MemoryImage(profilePhoto),
              width: 48,
              height: 48,
              fit: pw.BoxFit.cover,
            ),
          );
    final withPhoto = photo == null
        ? header
        : pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              photo,
              pw.SizedBox(width: 12),
              pw.Expanded(child: header),
            ],
          );

    if (isMinimal) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 12),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            withPhoto,
            pw.Container(height: 0.7, color: accent),
          ],
        ),
      );
    }
    if (isClassic) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 12),
        child: pw.Column(
          children: [
            withPhoto,
            pw.SizedBox(height: 9),
            pw.Container(height: 1.5, color: accent),
          ],
        ),
      );
    }
    if (isExecutive) {
      final isSplitSidebar = style == 'split_sidebar';
      return pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 14),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(height: isSplitSidebar ? 7 : 4, color: accent),
            pw.SizedBox(height: 8),
            withPhoto,
            pw.SizedBox(height: 7),
            pw.Container(height: isSplitSidebar ? 2 : 0.7, color: accent),
          ],
        ),
      );
    }
    if (isPhotoHeader) {
      return pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 14),
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: accent,
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: withPhoto,
      );
    }
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 14),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(height: 4, color: accent),
          pw.SizedBox(height: 8),
          withPhoto,
        ],
      ),
    );
  }

  List<pw.Widget> _buildPersonalRemainder(
    ResumeEditorEntry personalEntry,
    pw.Font bodyFont,
  ) {
    final extras = personalEntry.bullets.where((bullet) {
      final content = bullet.content.toLowerCase();
      return !content.startsWith('email:') &&
          !content.startsWith('phone:') &&
          !content.startsWith('summary:');
    }).toList();
    return [
      for (final bullet in extras)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            _safePdfText(bullet.content),
            style: pw.TextStyle(font: bodyFont, fontSize: 9),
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
    final headingColor = PdfColors.black;
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            _safePdfText(title.toUpperCase()),
            style: pw.TextStyle(
              font: headingFont,
              fontSize: 11,
              color: headingColor,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Container(
            height: minimal
                ? 0.5
                : classic
                ? 0.6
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
    ].join('  |  ');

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
                  style: pw.TextStyle(font: bodyBold, fontSize: 10),
                ),
              ),
              if (dates.isNotEmpty)
                pw.SizedBox(
                  width: 120,
                  child: pw.Text(
                    _safePdfText(dates),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      font: bodyFont,
                      fontSize: 8,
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
                fontSize: 8.5,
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
                fontSize: 8.5,
                lineSpacing: minimal ? 2 : 1.2,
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
              width: 7,
              height: 7,
              margin: const pw.EdgeInsets.only(top: 4, right: 7),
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

  List<String> _personalValues(List<Bullet> bullets, List<String> labels) {
    return [
      for (final bullet in bullets)
        for (final label in labels)
          if (bullet.content.toLowerCase().startsWith(label.toLowerCase()))
            bullet.content.substring(label.length).trim(),
    ].where((value) => value.isNotEmpty).toList(growable: false);
  }

  String? _personalValue(List<Bullet> bullets, String label) {
    for (final bullet in bullets) {
      if (bullet.content.toLowerCase().startsWith(label.toLowerCase())) {
        return bullet.content.substring(label.length).trim();
      }
    }
    return null;
  }

  bool _usesSerifHeading(String headingFont) {
    final normalized = headingFont.toLowerCase();
    return normalized.contains('lora') || normalized.contains('playfair');
  }

  String _safePdfText(String text) {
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
        default:
          if (rune >= 0x20 && rune <= 0xFF && (rune < 0x80 || rune > 0x9F)) {
            output.writeCharCode(rune);
          } else if (rune == 0x09 || rune == 0x0A || rune == 0x0D) {
            output.write(' ');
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
      return PdfColor(0x2D / 255, 0xD4 / 255, 0xBF / 255);
    }
    final red = int.parse(hex.substring(0, 2), radix: 16);
    final green = int.parse(hex.substring(2, 4), radix: 16);
    final blue = int.parse(hex.substring(4, 6), radix: 16);
    return PdfColor(red / 255, green / 255, blue / 255);
  }

  bool _isDarkAccentColor(String value) {
    final hex = value.startsWith('#') ? value.substring(1) : value;
    if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(hex)) {
      return true;
    }
    final red = int.parse(hex.substring(0, 2), radix: 16) / 255;
    final green = int.parse(hex.substring(2, 4), radix: 16) / 255;
    final blue = int.parse(hex.substring(4, 6), radix: 16) / 255;
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue < 0.179;
  }
}
