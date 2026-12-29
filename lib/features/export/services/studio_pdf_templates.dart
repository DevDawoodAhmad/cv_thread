import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../domain/models/resume_editor_data.dart';
import '../../../domain/models/resume_date_format.dart';
import '../../templates/photo_frame.dart';
import '../../templates/studio_styles.dart';

pw.MultiPage studioPage(ResumeEditorData data, StudioStyle s,
    {required pw.Font body, required pw.Font bold, required pw.Font heading,
      Uint8List? photo, PhotoSize size = const PhotoSize(), double scale = 1}) {
  final layout = data.resume.layout;
  scale *= layout.textScale;
  // Only a colour picked on the preview screen replaces the design's own.
  const picked = ['#2DD4BF', '#0E9488', '#E05A47', '#1E3A5F', '#374151', '#1B4D3E'];
  final chosen = data.resume.accentColor.toUpperCase();
  final ink = PdfColor.fromInt(s.ink),
      accent = picked.contains(chosen)
          ? PdfColor.fromHex(chosen)
          : PdfColor.fromInt(s.accent);
  size = PhotoSize(
      size.width * layout.photoScale, size.height * layout.photoScale);
  pw.Text text(String v, double size, {pw.Font? font, PdfColor? color}) =>
      pw.Text(v,
          style: pw.TextStyle(
              font: font ?? body,
              fontSize: size * scale,
              lineSpacing: layout.lineGap,
              color: color ?? ink));

  final personal = data.sectionOf('personal')?.entries;
  final me = personal == null || personal.isEmpty ? null : personal.first;
  final details = [for (final b in me?.bullets ?? []) b.content as String];
  final label = RegExp(r'^[A-Za-z ]+:\s*');
  final summary = details
      .where((d) => d.startsWith('Summary:'))
      .map((d) => d.replaceFirst(label, ''))
      .join(' ');
  final contacts = details
      .where((d) => !d.startsWith('Summary:'))
      .map((d) => d.replaceFirst(label, ''))
      .where((d) => d.trim().isNotEmpty);

  final violet = s.shape == 'triangle';
  final side = <pw.Widget>[
    if (contacts.isNotEmpty) text('Contact', 12, font: heading, color: accent),
    for (final c in contacts)
      if (layout.linksAsNames && (c.startsWith('http') || c.contains('.com/')))
        pw.UrlLink(
            destination: c.startsWith('http') ? c : 'https://$c',
            child: text(
                Uri.tryParse(c.startsWith('http') ? c : 'https://$c')?.host ?? c,
                8.5,
                color: accent))
      else
        text(c, 8.5),
  ];
  if (violet && summary.isNotEmpty) {
    side.addAll([
      pw.SizedBox(height: 12 * layout.sectionSpacing),
      text('Short bio', 12, font: heading, color: accent),
      text(summary, 9),
    ]);
  }
  final main = <pw.Widget>[
    if (!violet && summary.isNotEmpty) text(summary, 9),
  ];
  for (final section in data.sections) {
    final type = section.section.type;
    if (type == 'personal' || !section.section.isVisible) continue;
    if (section.entries.isEmpty) continue;
    final narrow =
        const ['skills', 'languages', 'certifications'].contains(type) ||
            (violet && type == 'education');
    final out = narrow ? side : main;
    out.add(pw.SizedBox(height: 12 * layout.sectionSpacing));
    out.add(text(section.section.title, 12, font: heading, color: accent));
    for (final item in section.entries) {
      final e = item.entry;
      final dates = ResumeDateFormat.range(
          startDate: e.startDate, endDate: e.endDate, isCurrent: e.isCurrent);
      final meta = [e.subtitle, e.location, dates]
          .whereType<String>()
          .where((d) => d.isNotEmpty)
          .join('  |  ');
      out.add(pw.SizedBox(height: 4));
      if (e.title.isNotEmpty) out.add(text(e.title, 9.5, font: bold));
      if (meta.isNotEmpty) out.add(text(meta, 8));
      for (final b in item.bullets) {
        out.add(pw.Bullet(
            text: b.content,
            bulletColor: accent,
            bulletSize: 3,
            style: pw.TextStyle(font: body,
                fontSize: 8.5 * scale,
                lineSpacing: layout.lineGap,
                color: ink)));
      }
    }
  }

  pw.Widget circle(double size) => pw.Container(
      width: size,
      height: size,
      decoration: pw.BoxDecoration(color: accent, shape: pw.BoxShape.circle));

  pw.Widget wash(double size, int color) => pw.Container(
      width: size,
      height: size,
      decoration: pw.BoxDecoration(
          color: PdfColor.fromInt(color), shape: pw.BoxShape.circle));

  pw.Widget background(pw.Context context) => pw.FullPage(
    ignoreMargins: true,
    child: pw.Stack(children: [
      pw.Positioned.fill(
          child: pw.Container(color: PdfColor.fromInt(s.page))),
      if (s.shape == 'circles') ...[
        pw.Positioned(right: -50, top: -40, child: circle(140)),
        pw.Positioned(left: -30, bottom: -60, child: circle(120)),
      ],
      if (s.shape == 'corner') ...[
        pw.Positioned(left: -70, top: -80, child: wash(230, 0xFFE4F4CF)),
        pw.Positioned(left: -60, bottom: -90, child: wash(180, 0xFFE6F0FF)),
      ],
      if (s.shape == 'splash')
        pw.Positioned(left: -20, top: -25, child: wash(170, 0xFFC5F4E3)),
      if (s.shape == 'blush')
        pw.Positioned(right: -80, top: -90, child: wash(260, 0xFFFBE0E5)),
      if (s.shape == 'squares')
        pw.Positioned(
            left: 24, top: 24, child: pw.Container(width: 14, height: 14, color: accent)),
      if (s.shape == 'peach')
        pw.Positioned(
            right: 0,
            top: 0,
            child: pw.Container(
                width: 210,
                height: 180,
                color: PdfColor.fromInt(0xFFFDEBDD))),
      if (s.shape == 'block')
        pw.Positioned(
            right: 24, top: 24, child: pw.Container(width: 26, height: 26, color: accent)),
      if (s.shape == 'triangle' && context.pageNumber == 1)
        pw.Positioned(
            left: (PdfPageFormat.a4.width - 320) / 2,
            top: 0,
            child: pw.CustomPaint(
                size: const PdfPoint(320, 170),
                painter: (canvas, size) => canvas
                  ..moveTo(0, size.y)
                  ..lineTo(size.x, size.y)
                  ..lineTo(size.x / 2, 0)
                  ..closePath()
                  ..setFillColor(accent)
                  ..fillPath())),
    ]),
  );

  final name = me?.entry.title.trim() ?? '';
  final centered = s.shape == 'squares' || s.shape == 'triangle';
  pw.Widget? portrait;
  if (photo != null) {
    final image = pw.MemoryImage(photo);
    final top = pw.Radius.circular(
        size.width / 2 < size.height ? size.width / 2 : size.height);
    const corner = pw.Radius.circular(8);
    portrait = s.photoShape == 'circle'
        ? pw.ClipOval(
        child: pw.Image(image,
            width: size.width, height: size.height, fit: pw.BoxFit.cover))
        : pw.Container(
      width: size.width,
      height: size.height,
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.only(
            topLeft: s.photoShape == 'arch' ? top : corner,
            topRight: s.photoShape == 'arch' ? top : corner,
            bottomLeft: corner,
            bottomRight: corner),
        image: pw.DecorationImage(image: image, fit: pw.BoxFit.cover),
      ),
    );
  }
  final centeredHeader = pw.Center(
      child: pw.Column(children: [
        if (portrait != null)
          portrait
        else if (violet)
          pw.SizedBox(height: size.height),
        pw.SizedBox(height: violet ? 58 : 8),
        text(name.isEmpty ? data.resume.title : name, 24, font: heading),
        text(me?.entry.subtitle ?? '', 11, color: accent),
      ]));

  final header = pw.Row(children: [
    if (portrait != null) ...[portrait, pw.SizedBox(width: 20)],
    pw.Expanded(
        child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              text(name.isEmpty ? data.resume.title : name, 28, font: heading),
              text(me?.entry.subtitle ?? '', 11, color: accent),
            ])),
  ]);

  return pw.MultiPage(
    pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(36 * layout.pageMargin),
        buildBackground: background),
    footer: !layout.showPageNumbers
        ? null
        : (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: text('${context.pageNumber} / ${context.pagesCount}', 8)),
    build: (context) => [
      centered ? centeredHeader : header,
      pw.SizedBox(height: 22),
      if (s.shape == 'single') ...[...side, ...main],
      if (s.shape != 'single') pw.Partitions(children: [
        pw.Partition(
            width: violet ? 200 : 160,

            child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: side)),
        pw.Partition(
            child: pw.Padding(
                padding: const pw.EdgeInsets.only(left: 18),
                child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: main))),
      ]),
    ],
  );
}