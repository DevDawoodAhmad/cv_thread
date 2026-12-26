import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;

import '../../../domain/models/bullet.dart';
import '../../../domain/models/personal_details.dart';
import '../../../domain/models/resume_date_format.dart';
import '../../../domain/models/resume_editor_data.dart';
import '../../../features/editor/services/local_photo_store.dart';
import '../../../features/templates/template_catalog.dart';
import 'resume_pdf_generator.dart';

class ResumeDocxGenerator {
  const ResumeDocxGenerator();

  static String sanitizeFilename(String title) =>
      ResumePdfGenerator.sanitizeFilename(title);

  /// A Word file that looks exactly like the preview: each PDF page is placed
  /// as a full A4 picture. The text in it cannot be edited or searched.
  Uint8List buildPageImageDocx(List<Uint8List> pages) {
    const width = 7560000, height = 10692000; // A4 in EMU
    final body = StringBuffer();
    final relations = StringBuffer();
    final archive = Archive();
    for (var index = 0; index < pages.length; index++) {
      final number = index + 1;
      archive.addFile(
        ArchiveFile(
          'word/media/page$number.png',
          pages[index].length,
          pages[index],
        ),
      );
      relations.write(
        '<Relationship Id="rIdPage$number" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/page$number.png"/>',
      );
      body.write(
        '<w:p><w:pPr>${index == 0 ? '' : '<w:pageBreakBefore/>'}'
            '<w:spacing w:before="0" w:after="0"/></w:pPr><w:r><w:drawing>'
            '<wp:anchor distT="0" distB="0" distL="0" distR="0" simplePos="0" relativeHeight="$number" behindDoc="0" locked="0" layoutInCell="1" allowOverlap="1">'
            '<wp:simplePos x="0" y="0"/>'
            '<wp:positionH relativeFrom="page"><wp:posOffset>0</wp:posOffset></wp:positionH>'
            '<wp:positionV relativeFrom="page"><wp:posOffset>0</wp:posOffset></wp:positionV>'
            '<wp:extent cx="$width" cy="$height"/><wp:wrapNone/>'
            '<wp:docPr id="$number" name="Page $number"/>'
            '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            '<pic:pic><pic:nvPicPr><pic:cNvPr id="$number" name="Page $number"/><pic:cNvPicPr/></pic:nvPicPr>'
            '<pic:blipFill><a:blip r:embed="rIdPage$number"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
            '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$width" cy="$height"/></a:xfrm>'
            '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
            '</a:graphicData></a:graphic></wp:anchor></w:drawing></w:r></w:p>',
      );
    }
    void add(String name, String xml) => archive.addFile(
      ArchiveFile.string(
        name,
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>$xml',
      ),
    );
    add(
      '[Content_Types].xml',
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Default Extension="png" ContentType="image/png"/>'
          '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
          '</Types>',
    );
    add(
      '_rels/.rels',
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
          '</Relationships>',
    );
    add(
      'word/_rels/document.xml.rels',
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">$relations</Relationships>',
    );
    add(
      'word/document.xml',
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
          'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
          'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
          'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
          'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
          '<w:body>$body<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
          '<w:pgMar w:top="0" w:right="0" w:bottom="0" w:left="0"/>'
          '</w:sectPr></w:body></w:document>',
    );
    return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
  }

  Future<Uint8List> buildDocx(ResumeEditorData document) async {
    final output = document.forOutput;
    final personal = output.sectionOf('personal');
    final personalItem = personal == null || personal.entries.isEmpty
        ? null
        : personal.entries.first;
    final personalEntry = personalItem?.entry;
    final photoPath = personalEntry?.photoPath;
    final photoBytes =
    personalEntry?.includePhoto == true &&
        cvTemplateSupportsPhoto(output.resume.templateId) &&
        photoPath?.trim().isNotEmpty == true
        ? await LocalPhotoStore.read(photoPath!)
        : null;
    final photoExtension = photoPath == null
        ? null
        : path.extension(photoPath).toLowerCase();
    final photoFormat = photoExtension == '.png' ? 'png' : 'jpeg';
    final accent = _normalizeAccent(output.resume.accentColor);
    final templateId = cvTemplateLayoutId(
      output.resume.templateId,
    ).toLowerCase();
    final centeredHeader = templateId == 'classic';
    final photoHeaderTextColor = _isDarkAccent(accent) ? 'FFFFFF' : '202927';
    final paragraphs = <String>[];

    if (photoBytes != null) {
      paragraphs.add(_photoParagraph());
    }
    final name = personalEntry?.title.trim() ?? '';
    paragraphs.add(
      _paragraph(
        name.isEmpty ? output.resume.title : name,
        bold: true,
        fontSize: 36,
        color: templateId == 'photo_header' ? photoHeaderTextColor : '202927',
        alignment: centeredHeader ? 'center' : null,
        bottomRule: templateId == 'classic' || templateId == 'split_sidebar',
        shading: templateId == 'photo_header' ? accent : null,
        accent: accent,
      ),
    );
    if (personalEntry?.subtitle?.trim().isNotEmpty == true) {
      paragraphs.add(
        _paragraph(
          personalEntry!.subtitle!.trim(),
          fontSize: 22,
          color: templateId == 'photo_header' ? photoHeaderTextColor : accent,
          alignment: centeredHeader ? 'center' : null,
          shading: templateId == 'photo_header' ? accent : null,
        ),
      );
    }
    final contactDetails = <String>[
      if (personalEntry?.location?.trim().isNotEmpty == true)
        personalEntry!.location!.trim(),
      if (personalItem != null)
        ..._personalValues(personalItem.bullets, [
          'Email:',
          'Phone:',
          for (final label in professionalLinkLabels) '$label:',
        ]),
    ];
    if (contactDetails.isNotEmpty) {
      paragraphs.add(
        _paragraph(
          contactDetails.join(' | '),
          fontSize: 18,
          alignment: centeredHeader ? 'center' : null,
        ),
      );
    }
    final summary = personalItem == null
        ? null
        : _personalValue(personalItem.bullets, 'Summary:');
    if (summary?.isNotEmpty == true) {
      paragraphs.add(_paragraph(summary!, fontSize: 18));
    }

    for (final section in output.sections) {
      if (section.section.type.toLowerCase() == 'personal' ||
          section.entries.isEmpty ||
          (section.section.type.toLowerCase() == 'skills' &&
              section.entries.every(
                    (item) => item.entry.title.trim().isEmpty,
              ))) {
        continue;
      }
      paragraphs.add(
        _paragraph(
          section.section.title.toUpperCase(),
          bold: true,
          fontSize: 24,
          color: templateId == 'ats_clean' ? '202927' : accent,
          bottomRule: templateId != 'ats_clean',
          accent: accent,
        ),
      );
      if (section.section.type.toLowerCase() == 'skills') {
        paragraphs.add(
          _skillsTable(
            section.entries
                .map((item) => item.entry.title.trim())
                .where((title) => title.isNotEmpty)
                .toList(growable: false),
          ),
        );
        continue;
      }

      for (final item in section.entries) {
        final entry = item.entry;
        if (entry.title.trim().isNotEmpty) {
          paragraphs.add(
            _paragraph(
              templateId == 'timeline'
                  ? '●  ${entry.title.trim()}'
                  : entry.title.trim(),
              bold: true,
              fontSize: 22,
              leftRule:
              templateId == 'timeline' || templateId == 'split_sidebar',
              accent: accent,
            ),
          );
        }
        final details = <String>[
          if (entry.subtitle?.trim().isNotEmpty == true) entry.subtitle!.trim(),
          if (entry.location?.trim().isNotEmpty == true) entry.location!.trim(),
          if (ResumeDateFormat.range(
            startDate: entry.startDate,
            endDate: entry.endDate,
            isCurrent: entry.isCurrent,
          ).isNotEmpty)
            ResumeDateFormat.range(
              startDate: entry.startDate,
              endDate: entry.endDate,
              isCurrent: entry.isCurrent,
            ),
        ];
        if (details.isNotEmpty) {
          paragraphs.add(_paragraph(details.join(' | '), fontSize: 18));
        }
        for (final bullet in item.bullets) {
          paragraphs.add(
            _paragraph('•  ${bullet.content.trim()}', fontSize: 18),
          );
        }
      }
    }

    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          '[Content_Types].xml',
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
              '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
              '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
              '<Default Extension="xml" ContentType="application/xml"/>'
              '<Default Extension="jpeg" ContentType="image/jpeg"/>'
              '<Default Extension="png" ContentType="image/png"/>'
              '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
              '</Types>',
        ),
      )
      ..addFile(
        ArchiveFile.string(
          '_rels/.rels',
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
              '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
              '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
              '</Relationships>',
        ),
      );
    if (photoBytes != null) {
      archive
        ..addFile(
          ArchiveFile.string(
            'word/_rels/document.xml.rels',
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
                '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
                '<Relationship Id="rIdPhoto" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/profile_photo.$photoFormat"/>'
                '</Relationships>',
          ),
        )
        ..addFile(
          ArchiveFile(
            'word/media/profile_photo.$photoFormat',
            photoBytes.length,
            photoBytes,
          ),
        );
    }
    archive.addFile(
      ArchiveFile.string(
        'word/document.xml',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
            'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
            'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
            'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
            'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            '<w:body>${_withFont(paragraphs.join(), output.resume.bodyFont)}'
            '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
            '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/>'
            '</w:sectPr></w:body></w:document>',
      ),
    );
    return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
  }

  String _withFont(String xml, String family) {
    final name = _escapeXml(family).replaceAll('"', '');
    return xml.replaceAll(
      '<w:rPr>',
      '<w:rPr><w:rFonts w:ascii="$name" w:hAnsi="$name" w:cs="$name"/>',
    );
  }

  String _skillsTable(List<String> skills) {
    final rows = <String>[];
    for (var index = 0; index < skills.length; index += 2) {
      rows.add(
        '<w:tr>'
            '${_skillCell(skills[index])}'
            '${_skillCell(index + 1 < skills.length ? skills[index + 1] : '')}'
            '</w:tr>',
      );
    }
    return '<w:tbl>'
        '<w:tblPr><w:tblW w:w="0" w:type="auto"/>'
        '<w:tblBorders><w:top w:val="nil"/><w:left w:val="nil"/>'
        '<w:bottom w:val="nil"/><w:right w:val="nil"/>'
        '<w:insideH w:val="nil"/><w:insideV w:val="nil"/></w:tblBorders>'
        '</w:tblPr><w:tblGrid><w:gridCol w:w="4800"/>'
        '<w:gridCol w:w="4800"/></w:tblGrid>${rows.join()}</w:tbl>';
  }

  String _skillCell(String skill) {
    final content = skill.isEmpty ? '' : '- $skill';
    return '<w:tc><w:tcPr><w:tcW w:w="4800" w:type="dxa"/></w:tcPr>'
        '${_paragraph(content, fontSize: 18)}</w:tc>';
  }

  String _paragraph(
      String text, {
        bool bold = false,
        required int fontSize,
        String? color,
        String? alignment,
        bool bottomRule = false,
        String? shading,
        bool leftRule = false,
        String accent = '2DD4BF',
      }) {
    final formatting = StringBuffer()
      ..write('<w:rPr><w:sz w:val="$fontSize"/>');
    if (bold) {
      formatting.write('<w:b/>');
    }
    if (color != null) {
      formatting.write('<w:color w:val="$color"/>');
    }
    formatting.write('</w:rPr>');
    final paragraphProperties = StringBuffer('<w:spacing w:after="100"/>');
    if (alignment != null) {
      paragraphProperties.write('<w:jc w:val="$alignment"/>');
    }
    if (bottomRule) {
      paragraphProperties.write(
        '<w:pBdr><w:bottom w:val="single" w:sz="8" w:space="4" w:color="$accent"/></w:pBdr>',
      );
    }
    if (leftRule) {
      paragraphProperties.write(
        '<w:pBdr><w:left w:val="single" w:sz="16" w:space="6" w:color="$accent"/></w:pBdr>',
      );
    }
    if (shading != null) {
      paragraphProperties.write('<w:shd w:fill="$shading"/>');
    }
    return '<w:p><w:pPr>$paragraphProperties</w:pPr>'
        '<w:r>$formatting<w:t xml:space="preserve">${_escapeXml(text)}</w:t>'
        '</w:r></w:p>';
  }

  String _photoParagraph() {
    const extent = 685800;
    return '<w:p><w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">'
        '<wp:extent cx="$extent" cy="$extent"/><wp:docPr id="1" name="Profile photo"/>'
        '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<pic:pic><pic:nvPicPr><pic:cNvPr id="0" name="Profile photo"/>'
        '<pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="rIdPhoto"/>'
        '<a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
        '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$extent" cy="$extent"/></a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>'
        '</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>';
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

  String _normalizeAccent(String value) {
    final hex = value.startsWith('#') ? value.substring(1) : value;
    return RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(hex)
        ? hex.toUpperCase()
        : '2DD4BF';
  }

  bool _isDarkAccent(String hex) {
    final red = int.parse(hex.substring(0, 2), radix: 16);
    final green = int.parse(hex.substring(2, 4), radix: 16);
    final blue = int.parse(hex.substring(4, 6), radix: 16);
    return (0.299 * red) + (0.587 * green) + (0.114 * blue) < 150;
  }

  String _escapeXml(String value) {
    final safeText = String.fromCharCodes(
      value.runes.where(
            (rune) =>
        rune == 0x9 ||
            rune == 0xA ||
            rune == 0xD ||
            (rune >= 0x20 && rune <= 0xD7FF ||
                rune >= 0xE000 && rune <= 0xFFFD ||
                rune >= 0x10000 && rune <= 0x10FFFF),
      ),
    );
    return const HtmlEscape(HtmlEscapeMode.element).convert(safeText);
  }
}
