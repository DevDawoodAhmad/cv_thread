import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_colors.dart';
import '../services/pdf_rasterizer.dart';

class CoverLetterPreviewScreen extends StatefulWidget {
  const CoverLetterPreviewScreen({
    required this.bytes,
    required this.fileName,
    super.key,
  });

  final Uint8List bytes;
  final String fileName;

  @override
  State<CoverLetterPreviewScreen> createState() =>
      _CoverLetterPreviewScreenState();
}

class _CoverLetterPreviewScreenState extends State<CoverLetterPreviewScreen> {
  late Future<List<Uint8List>> _pages = rasterizePdf(widget.bytes);

  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cover letter preview'),
        actions: [
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _run(
                  () => Printing.sharePdf(
                bytes: Uint8List.fromList(widget.bytes),
                filename: widget.fileName,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Print or save',
            icon: const Icon(Icons.print_outlined),
            onPressed: () => _run(
                  () => Printing.layoutPdf(
                name: widget.fileName,
                format: PdfPageFormat.a4,
                onLayout: (_) async => Uint8List.fromList(widget.bytes),
              ),
            ),
          ),
        ],
      ),
      // SafeArea explicitly reserves the gesture / three-button navigation
      // region. The final page and its actions remain reachable on Android.
      body: SafeArea(
        top: false,
        bottom: true,
        child: FutureBuilder<List<Uint8List>>(
          future: _pages,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Could not draw the preview. You can still share or '
                            'print the PDF.\n\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => setState(() {
                          _pages = rasterizePdf(widget.bytes);
                        }),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                for (final page in snapshot.data!)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(color: Color(0x26000000), blurRadius: 12),
                      ],
                    ),
                    child: Image.memory(page),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
