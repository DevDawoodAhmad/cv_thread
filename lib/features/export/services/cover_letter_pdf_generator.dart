import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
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
    String company = '',
    String closing = '',
  }) async {
    final regular = await _font('Inter-Regular', pw.Font.helvetica);
    final bold = await _font('Inter-Bold', pw.Font.helveticaBold);
    final pdf = pw.Document(title: '$name - Cover Letter');
    final text = pw.TextStyle(font: regular, fontSize: 11, lineSpacing: 4);
    final paragraphs = body
        .trim()
        .split(RegExp(r'\n\s*\n'))
        .where((paragraph) => paragraph.trim().isNotEmpty);
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(54),
        build: (context) => [
          pw.Text(name.trim(), style: pw.TextStyle(font: bold, fontSize: 22)),
          if (role.trim().isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(role.trim(), style: text),
          ],
          pw.SizedBox(height: 24),
          if (company.trim().isNotEmpty) ...[
            pw.Text(company.trim(), style: text),
            pw.SizedBox(height: 12),
          ],
          pw.Text(
            recipient.trim().isEmpty
                ? 'Dear Hiring Manager,'
                : recipient.trim(),
            style: text,
          ),
          pw.SizedBox(height: 14),
          for (final paragraph in paragraphs) ...[
            // "span" lets a long paragraph continue on the next page.
            // Without it the layout fails and export never finishes.
            pw.Text(
              paragraph.trim(),
              style: text,
              overflow: pw.TextOverflow.span,
            ),
            pw.SizedBox(height: 12),
          ],
          pw.SizedBox(height: 10),
          pw.Text(
            closing.trim().isEmpty ? 'Sincerely,' : closing.trim(),
            style: text,
          ),
          pw.SizedBox(height: 14),
          pw.Text(name.trim(), style: pw.TextStyle(font: bold, fontSize: 11)),
        ],
      ),
    );
    return pdf.save();
  }

  Future<pw.Font> _font(String file, pw.Font Function() fallback) async {
    try {
      return pw.Font.ttf(await rootBundle.load('assets/fonts/$file.ttf'));
    } catch (_) {
      return fallback();
    }
  }
}
