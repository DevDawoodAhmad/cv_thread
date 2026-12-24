import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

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
    final pdf = pw.Document(title: '$name - Cover Letter');
    final paragraphs = body
        .trim()
        .split(RegExp(r'\n\s*\n'))
        .where((paragraph) => paragraph.trim().isNotEmpty);
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(54, 54, 54, 54),
        build: (context) => [
          pw.Text(
            name.trim(),
            style: pw.TextStyle(font: pw.Font.helveticaBold(), fontSize: 22),
          ),
          if (role.trim().isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              role.trim(),
              style: pw.TextStyle(font: pw.Font.helvetica(), fontSize: 12),
            ),
          ],
          pw.SizedBox(height: 28),
          pw.Text(
            recipient.trim().isEmpty
                ? 'Dear Hiring Manager,'
                : recipient.trim(),
            style: pw.TextStyle(font: pw.Font.helvetica(), fontSize: 11),
          ),
          pw.SizedBox(height: 14),
          for (final paragraph in paragraphs) ...[
            pw.Text(
              paragraph.trim(),
              style: pw.TextStyle(
                font: pw.Font.helvetica(),
                fontSize: 11,
                lineSpacing: 4,
              ),
            ),
            pw.SizedBox(height: 12),
          ],
          pw.SizedBox(height: 10),
          pw.Text(
            'Sincerely,',
            style: pw.TextStyle(font: pw.Font.helvetica(), fontSize: 11),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            name.trim(),
            style: pw.TextStyle(font: pw.Font.helveticaBold(), fontSize: 11),
          ),
        ],
      ),
    );
    return pdf.save();
  }
}
