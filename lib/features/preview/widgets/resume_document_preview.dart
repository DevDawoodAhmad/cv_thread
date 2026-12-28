import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/models/resume_editor_data.dart';
import '../../export/services/pdf_rasterizer.dart';
import '../../export/services/resume_pdf_generator.dart';

typedef ResumePageRenderer =
Future<List<Uint8List>> Function(ResumeEditorData data, double textScale);

/// Renders the actual exported PDF, with swipe navigation between pages.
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
  static final Map<String, List<Uint8List>> _cache = {};
  static const _cacheLimit = 8;

  final PageController _pageController = PageController();
  bool _isRendering = false;
  List<Uint8List>? _pages;
  Object? _error;
  int _request = 0;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ResumeDocumentPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.source, widget.source) ||
        oldWidget.textScale != widget.textScale) {
      _currentPage = 0;
      _render();
    }
  }

  Future<void> _render() async {
    final request = ++_request;
    final key = _cacheKey();
    final cached = _cache[key];
    if (cached != null) {
      setState(() {
        _pages = cached;
        _error = null;
        _isRendering = false;
        _currentPage = 0;
      });
      if (_pageController.hasClients) _pageController.jumpToPage(0);
      return;
    }

    setState(() {
      _isRendering = true;
      _error = null;
    });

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
      if (!mounted || request != _request) return;
      setState(() {
        _pages = pages;
        _error = null;
        _isRendering = false;
        _currentPage = 0;
      });
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error;
        _isRendering = false;
      });
    }
  }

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
            child: Column(
              children: [
                Text(
                  'Could not draw the preview: $_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _render,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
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
        else ...[
            AspectRatio(
              aspectRatio: 210 / 297,
              child: PageView.builder(
                key: const ValueKey('resume_page_swiper'),
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) => DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.resumePage,
                    boxShadow: [
                      BoxShadow(color: Color(0x26000000), blurRadius: 12),
                    ],
                  ),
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
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Previous page',
                  onPressed: _currentPage == 0
                      ? null
                      : () => _pageController.previousPage(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                  ),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  'Page ${_currentPage + 1} of ${pages.length}',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  tooltip: 'Next page',
                  onPressed: _currentPage >= pages.length - 1
                      ? null
                      : () => _pageController.nextPage(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                  ),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const Text(
              'Swipe left or right to browse pages',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.hintText, fontSize: 11),
            ),
          ],
      ],
    );
  }
}
