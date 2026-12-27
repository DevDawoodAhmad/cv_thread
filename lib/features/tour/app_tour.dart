import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/daos/app_preferences_dao.dart';
import '../../data/local/app_database.dart';

/// Increase this to replay the tour (used by Settings).
final tourReplayRequests = ValueNotifier<int>(0);

const _tourDoneKey = 'shell_tour_done';

Future<bool> isTourPending() async {
  try {
    final database = await AppDatabase.instance.database;
    return !await AppPreferencesDao(database).getBool(_tourDoneKey);
  } catch (error) {
    debugPrint('Could not read the tour setting: $error');
    return false;
  }
}

Future<void> saveTourDone() async {
  try {
    final database = await AppDatabase.instance.database;
    await AppPreferencesDao(database).setBool(_tourDoneKey, true);
  } catch (error) {
    debugPrint('Could not save the tour setting: $error');
  }
}

class TourStep {
  const TourStep(this.title, this.message, this.target);

  final String title;
  final String message;

  /// Where the highlighted widget is on screen, or null if it is not there.
  final Rect? Function() target;
}

/// The screen area of the widget holding [key].
Rect? tourRect(GlobalKey key) {
  final box = key.currentContext?.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

class AppTourOverlay extends StatefulWidget {
  const AppTourOverlay({
    required this.steps,
    required this.onFinished,
    super.key,
  });

  final List<TourStep> steps;
  final VoidCallback onFinished;

  @override
  State<AppTourOverlay> createState() => _AppTourOverlayState();
}

class _AppTourOverlayState extends State<AppTourOverlay> {
  int _index = 0;
  Rect? _hole;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Measures again after rotation or a text size change.
    MediaQuery.sizeOf(context);
    _measure();
  }

  void _measure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _hole = widget.steps[_index].target()?.inflate(6));
    });
  }

  void _next() {
    if (_index == widget.steps.length - 1) {
      widget.onFinished();
      return;
    }
    setState(() => _index++);
    _measure();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final size = MediaQuery.sizeOf(context);
    final hole = _hole ?? (size.center(Offset.zero) & Size.zero);
    final cardBelow = hole.center.dy < size.height / 2;
    final isLast = _index == widget.steps.length - 1;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Blocks taps on the app while the tour is open.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: TweenAnimationBuilder<Rect?>(
                tween: RectTween(end: hole),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOutCubic,
                builder: (context, rect, _) =>
                    CustomPaint(painter: _SpotlightPainter(rect ?? hole)),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: cardBelow ? hole.bottom + 16 : null,
            bottom: cardBelow ? null : size.height - hole.top + 16,
            child: Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.raisedSurface,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_index + 1} of ${widget.steps.length}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step.title,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step.message,
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: widget.onFinished,
                          child: const Text('Skip tour'),
                        ),
                        FilledButton(
                          // The app theme makes buttons full width, which
                          // cannot be laid out inside a Row.
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(120, 48),
                          ),
                          onPressed: _next,
                          child: Text(isLast ? 'Get started' : 'Next'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(this.hole);

  final Rect hole;

  @override
  void paint(Canvas canvas, Size size) {
    final rounded = RRect.fromRectAndRadius(hole, const Radius.circular(18));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(rounded),
      ),
      Paint()..color = const Color(0xCC000000),
    );
    canvas.drawRRect(
      rounded,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) => oldDelegate.hole != hole;
}