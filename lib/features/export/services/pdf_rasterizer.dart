import 'dart:typed_data';

import 'package:printing/printing.dart';

/// Turns PDF pages into images. Fails after a while instead of leaving a
/// spinner on screen for ever.
Future<List<Uint8List>> rasterizePdf(Uint8List bytes, {double dpi = 120}) async {
  final pages = <Uint8List>[];
  // A copy, because some platforms take ownership of the buffer.
  final stream = Printing.raster(
    Uint8List.fromList(bytes),
    dpi: dpi,
  ).timeout(const Duration(seconds: 20));
  await for (final page in stream) {
    pages.add(await page.toPng());
  }
  if (pages.isEmpty) {
    throw StateError('The PDF has no pages to show.');
  }
  return pages;
}
