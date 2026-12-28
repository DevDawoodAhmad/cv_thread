import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'invoice.dart';

Future<Uint8List> buildInvoicePdf(Invoice invoice) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
  );
  const accent = PdfColor.fromInt(0xFF0E9488);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final dated = invoice.items.any((item) => item.made != null);
  final strong = pw.TextStyle(font: bold);

  pw.Widget total(String label, double value, {bool large = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 4),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: large ? strong : null),
            pw.Text(invoice.money(value), style: large ? strong : null),
          ],
        ),
      );

  pw.Widget party(String title, String text) => pw.Expanded(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: strong.copyWith(color: accent)),
        pw.SizedBox(height: 4),
        pw.Text(text),
      ],
    ),
  );

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (context) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'INVOICE',
              style: strong.copyWith(fontSize: 28, color: accent),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(invoice.number, style: strong),
                pw.Text('Date: ${formatDate(invoice.issued)}'),
                pw.Text('Due: ${formatDate(invoice.due)}'),
                if (invoice.paid)
                  pw.Text('PAID', style: strong.copyWith(color: accent)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 28),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            party('FROM', invoice.from),
            pw.SizedBox(width: 24),
            party('BILL TO', invoice.to),
          ],
        ),
        pw.SizedBox(height: 24),
        pw.TableHelper.fromTextArray(
          headers: ['Description', 'Qty', 'Price', 'Amount'],
          data: [
            for (final item in invoice.items)
              [
                dated && item.made != null
                    ? '${item.description}\nMFG: ${formatDate(item.made!)}'
                    : item.description,
                item.quantity.toString().replaceAll(RegExp(r'\.0$'), ''),
                item.price.toStringAsFixed(2),
                item.total.toStringAsFixed(2),
              ],
          ],
          headerStyle: strong.copyWith(color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: accent),
          border: const pw.TableBorder(
            horizontalInside: pw.BorderSide(color: PdfColors.grey300),
          ),
          columnWidths: {
            0: const pw.FlexColumnWidth(4),
            1: const pw.FlexColumnWidth(1),
            2: const pw.FlexColumnWidth(1.6),
            3: const pw.FlexColumnWidth(1.6),
          },
          cellAlignments: {
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
          },
        ),
        pw.SizedBox(height: 12),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 230,
            child: pw.Column(
              children: [
                total('Subtotal', invoice.subtotal),
                if (invoice.appliedDiscount > 0)
                  total('Discount', -invoice.appliedDiscount),
                if (invoice.taxPercent > 0)
                  total('Tax (${invoice.taxPercent}%)', invoice.tax),
                pw.Divider(color: accent),
                total('Total', invoice.total, large: true),
              ],
            ),
          ),
        ),
        if (invoice.notes.isNotEmpty) ...[
          pw.SizedBox(height: 24),
          pw.Text('NOTES', style: strong.copyWith(color: accent)),
          pw.Paragraph(text: invoice.notes),
        ],
      ],
    ),
  );
  return document.save();
}
