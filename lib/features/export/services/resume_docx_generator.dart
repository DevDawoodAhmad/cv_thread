import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../../domain/models/resume_editor_data.dart';

class ResumeDocxGenerator {
  const ResumeDocxGenerator();

  Uint8List buildDocx(ResumeEditorData document) {
    final paragraphs = <String>[
      _paragraph(document.resume.title, bold: true, fontSize: 36),
    ];

    for (final section in document.sections) {
      if (!section.section.isVisible || section.entries.isEmpty) {
        continue;
      }
      paragraphs.add(
        _paragraph(section.section.title, bold: true, fontSize: 26),
      );
      for (final item in section.entries) {
        final entry = item.entry;
        if (entry.title.trim().isNotEmpty) {
          paragraphs.add(_paragraph(entry.title, bold: true, fontSize: 22));
        }
        final details = <String>[
          if (entry.subtitle?.trim().isNotEmpty == true) entry.subtitle!.trim(),
          if (entry.location?.trim().isNotEmpty == true) entry.location!.trim(),
          if (entry.startDate?.trim().isNotEmpty == true)
            entry.startDate!.trim(),
          if (entry.isCurrent)
            'Present'
          else if (entry.endDate?.trim().isNotEmpty == true)
            entry.endDate!.trim(),
        ];
        if (details.isNotEmpty) {
          paragraphs.add(_paragraph(details.join(' | '), fontSize: 18));
        }
        for (final bullet in item.bullets) {
          if (bullet.content.trim().isNotEmpty) {
            paragraphs.add(
              _paragraph('•  ${bullet.content.trim()}', fontSize: 18),
            );
          }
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
      )
      ..addFile(
        ArchiveFile.string(
          'word/document.xml',
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
              '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
              '<w:body>${paragraphs.join()}'
              '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
              '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/>'
              '</w:sectPr></w:body></w:document>',
        ),
      );

    return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
  }

  String _paragraph(String text, {bool bold = false, required int fontSize}) {
    final formatting = StringBuffer()
      ..write('<w:rPr>')
      ..write('<w:sz w:val="$fontSize"/>');
    if (bold) {
      formatting.write('<w:b/>');
    }
    formatting.write('</w:rPr>');
    return '<w:p><w:pPr><w:spacing w:after="100"/></w:pPr>'
        '<w:r>$formatting<w:t xml:space="preserve">${_escapeXml(text)}</w:t>'
        '</w:r></w:p>';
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
