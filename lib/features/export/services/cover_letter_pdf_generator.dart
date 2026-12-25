import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/app_config.dart';
import 'resume_pdf_generator.dart';

class CoverLetterPdfGenerator {
  const CoverLetterPdfGenerator();

  static String sanitizeFilename(String name) =>
      ResumePdfGenerator.sanitizeFilename(name);

  Future<Uint8List> buildPdf({
    required String name,
    required String role,
    required String recipient,
    required String body,
  }) async {
    final safeName = _safePdfText(name.trim());
    final safeRole = _safePdfText(role.trim());
    final safeRecipient = _safePdfText(
      recipient.trim().isEmpty ? 'Dear Hiring Manager,' : recipient.trim(),
    );
    final paragraphs = body
        .trim()
        .replaceAll('\r\n', '\n')
        .split(RegExp(r'\n\s*\n'))
        .map((paragraph) => _safePdfText(paragraph.trim()))
        .where((paragraph) => paragraph.isNotEmpty)
        .toList(growable: false);

    final bodyFont = pw.Font.helvetica();
    final boldFont = pw.Font.helveticaBold();

    final pdf = pw.Document(
      title: '${safeName.isEmpty ? 'Cover Letter' : safeName} - Cover Letter',
      author: AppConfig.appName,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(54, 52, 54, 52),
        theme: pw.ThemeData.withFont(base: bodyFont, bold: boldFont),
        build: (context) => [
          pw.Text(
            safeName.isEmpty ? 'Cover Letter' : safeName,
            style: pw.TextStyle(font: boldFont, fontSize: 22),
          ),
          if (safeRole.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              safeRole,
              style: pw.TextStyle(
                font: bodyFont,
                fontSize: 11.5,
                color: PdfColors.grey700,
              ),
            ),
          ],
          pw.SizedBox(height: 10),
          pw.Container(height: 1, color: PdfColors.grey300),
          pw.SizedBox(height: 22),
          pw.Text(
            safeRecipient,
            style: pw.TextStyle(font: bodyFont, fontSize: 11),
          ),
          pw.SizedBox(height: 14),
          for (final paragraph in paragraphs) ...[
            pw.Text(
              paragraph,
              style: pw.TextStyle(
                font: bodyFont,
                fontSize: 10.5,
                lineSpacing: 4,
              ),
            ),
            pw.SizedBox(height: 12),
          ],
          pw.SizedBox(height: 10),
          pw.Text(
            'Sincerely,',
            style: pw.TextStyle(font: bodyFont, fontSize: 10.5),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            safeName,
            style: pw.TextStyle(font: boldFont, fontSize: 11),
          ),
        ],
      ),
    );
    return pdf.save();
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
        case 0x00B7:
          output.write('|');
        case 0x2026:
          output.write('...');
        default:
          if (rune >= 0x20 && rune <= 0xFF && (rune < 0x80 || rune > 0x9F)) {
            output.writeCharCode(rune);
          } else if (rune == 0x0A) {
            output.write('\n');
          } else if (rune == 0x09 || rune == 0x0D) {
            output.write(' ');
          } else {
            output.write('?');
          }
      }
    }
    return output.toString();
  }
}
