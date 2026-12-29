import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/motion.dart';
import '../template_catalog.dart';
import '../template_tints.dart';
import 'template_miniature.dart';

/// Large centre template with its two neighbours peeking from the corners.
class TemplateCoverflow extends StatefulWidget {
  const TemplateCoverflow({
    required this.templates,
    required this.accentFor,
    required this.onChanged,
    this.initialIndex = 0,
    this.showLabel = true,
    super.key,
  });

  final List<CvTemplateOption> templates;
  final Color Function(CvTemplateOption) accentFor;
  final ValueChanged<int> onChanged;
  final int initialIndex;
  final bool showLabel;

  @override
  State<TemplateCoverflow> createState() => _TemplateCoverflowState();
}

class _TemplateCoverflowState extends State<TemplateCoverflow> {
  late final _pages = PageController(
      viewportFraction: 0.74, initialPage: widget.initialIndex, keepPage: false);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int i) => _pages.animateToPage(i,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubicEmphasized);

  @override
  Widget build(BuildContext context) {
    final current = widget.templates[_index];
    return Column(children: [
      Expanded(
        child: FadeSlideIn(
          child: LayoutBuilder(
            builder: (context, box) => PageView.builder(
              controller: _pages,
              clipBehavior: Clip.none,
              physics: const BouncingScrollPhysics(),
              allowImplicitScrolling: true,
              itemCount: widget.templates.length,
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _index = i);
                widget.onChanged(i);
              },
              itemBuilder: (context, i) => _card(i),
            ),
          ),
        ),
      ),
      if (widget.showLabel) AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Chip(
          key: ValueKey(current.id),
          backgroundColor: templateTint(current.id),
          side: BorderSide.none,
          shape: const StadiumBorder(),
          label: Text(current.label,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      ),
    ]);
  }

  Widget _card(int i) {
    final template = widget.templates[i];
    return AnimatedBuilder(
      animation: _pages,
      child: PressScale(
        child: GestureDetector(
          key: ValueKey('template-card-${template.id}'),
          onTap: () => _goTo(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 24),
            child: FittedBox(
              child: RepaintBoundary(
                child: TemplateMiniature(
                  templateId: template.id,
                  accentColor: widget.accentFor(template),
                  width: 280,
                  height: 396,
                ),
              ),
            ),
          ),
        ),
      ),
      builder: (context, child) {
        final page = _pages.hasClients && _pages.position.hasContentDimensions
            ? _pages.page ?? _index.toDouble()
            : _index.toDouble();
        final away = math.min((i - page).abs(), 1.0);
        // Neighbours stay upright and smaller, clear of the focused page.
        return Transform.scale(
          scale: 1 - away * 0.14,
          child: Opacity(opacity: 1 - away * 0.3, child: child),
        );
      },
    );
  }
}
