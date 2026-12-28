import 'package:flutter/material.dart';

/// Fade with a short upward slide, used for every pushed screen.
class SmoothPageTransitions extends PageTransitionsBuilder {
  const SmoothPageTransitions();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    final enter = CurvedAnimation(
        parent: animation, curve: Curves.easeInOutCubicEmphasized);
    final leave = CurvedAnimation(
        parent: secondary, curve: Curves.easeInOutCubicEmphasized);
    // The old screen drifts left while the new one slides in from the right.
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-0.12, 0))
          .animate(leave),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.22, 0), end: Offset.zero)
              .animate(enter),
          child: child,
        ),
      ),
    );
  }

  Duration get transitionDuration => const Duration(milliseconds: 450);
}

/// Fades its child in when [value] changes, without rebuilding its state.
class FadeOnChange extends StatefulWidget {
  const FadeOnChange({required this.value, required this.child, super.key});

  final Object value;
  final Widget child;

  @override
  State<FadeOnChange> createState() => _FadeOnChangeState();
}

class _FadeOnChangeState extends State<FadeOnChange>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420), value: 1);

  @override
  void didUpdateWidget(FadeOnChange old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved =
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.06), end: Offset.zero)
            .animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Shrinks slightly while a finger is on the child. Taps still reach the child.
class PressScale extends StatefulWidget {
  const PressScale({required this.child, super.key});

  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) => setState(() => _down = down);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}
