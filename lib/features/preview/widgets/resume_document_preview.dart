import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/models/resume_editor_data.dart';
import '../../export/services/pdf_rasterizer.dart';
import '../../export/services/resume_pdf_generator.dart';

typedef ResumePageRenderer =
Future<List<Uint8List>> Function(ResumeEditorData data, double textScale);

/// Shows the pages of the exported PDF itself, so the preview cannot differ
/// from the export.
class ResumeDocumentPreview extends StatefulWidget {
  ResumeDocumentPreview({
    required ResumeEditorData document,
    this.textScale = 1,
    super.key,
  }) : source = document,
        document = document.forOutput;

  final ResumeEditorData source;
  final ResumeEditorData document;
  final double textScale;

  /// Widget tests replace this because they have no PDF rasteriser.
  @visibleForTesting
  static ResumePageRenderer renderer = renderPdfPages;

  static Future<List<Uint8List>> renderPdfPages(
      ResumeEditorData data,
      double textScale,
      ) async {
    final bytes = await const ResumePdfGenerator().buildPdf(
      data,
      textScale: textScale,
    );
    return rasterizePdf(bytes);
  }

  @override
  State<ResumeDocumentPreview> createState() => _ResumeDocumentPreviewState();
}

class _ResumeDocumentPreviewState extends State<ResumeDocumentPreview> {
  /// Recently drawn pages, so going back to a template is instant.
  static final Map<String, List<Uint8List>> _cache = {};
  static const _cacheLimit = 8;

  bool _isRendering = false;
  List<Uint8List>? _pages;
  Object? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(ResumeDocumentPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.source, widget.source) ||
        oldWidget.textScale != widget.textScale) {
      _render();
    }
  }

  Future<void> _render() async {
    final request = ++_request;
    final key = _cacheKey();
    final cached = _cache[key];
    if (cached != null) {
      _pages = cached;
      _error = null;
      _isRendering = false;
      return;
    }
    _isRendering = true;
    try {
      final pages = await ResumeDocumentPreview.renderer(
        widget.document,
        widget.textScale,
      );
      if (pages.isNotEmpty) {
        _cache[key] = pages;
        if (_cache.length > _cacheLimit) {
          _cache.remove(_cache.keys.first);
        }
      }
      // A newer change may have started while this one was rendering.
      if (mounted && request == _request) {
        setState(() {
          _pages = pages;
          _error = null;
          _isRendering = false;
        });
      }
    } catch (error) {
      if (mounted && request == _request) {
        setState(() {
          _error = error;
          _isRendering = false;
        });
      }
    }
  }

  /// Everything that changes what the pages look like.
  String _cacheKey() {
    final resume = widget.document.resume;
    return jsonEncode([
      widget.textScale,
      resume.id,
      resume.title,
      resume.templateId,
      resume.accentColor,
      resume.headingFont,
      resume.bodyFont,
      resume.layout.encode(),
      for (final section in widget.document.sections)
        [
          section.section.title,
          section.section.type,
          for (final item in section.entries)
            [
              item.entry.toMap(),
              [for (final bullet in item.bullets) bullet.content],
            ],
        ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    return Column(
      key: const ValueKey('resume_document_preview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isRendering && pages != null)
          const LinearProgressIndicator(minHeight: 2),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Could not draw the preview: $_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.secondaryText),
            ),
          )
        else if (pages == null)
          const AspectRatio(
            aspectRatio: 210 / 297,
            child: ColoredBox(
              color: AppColors.resumePage,
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else
          for (var index = 0; index < pages.length; index++) ...[
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.resumePage,
                boxShadow: [
                  BoxShadow(color: Color(0x26000000), blurRadius: 12),
                ],
              ),
              child: AspectRatio(
                aspectRatio: 210 / 297,
                child: InteractiveViewer(
                  maxScale: 4,
                  child: Image.memory(
                    pages[index],
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Page ${index + 1} of ${pages.length}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ),
          ],
      ],
    );
  }
}
