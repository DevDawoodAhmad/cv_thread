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
      vsync: this, duration: const Duration(milliseconds: 550), value: 1);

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

/// Cross-fades between tabs. Every tab keeps its state and scroll position.
class SmoothTabs extends StatefulWidget {
  const SmoothTabs({required this.index, required this.children, super.key});

  final int index;
  final List<Widget> children;

  @override
  State<SmoothTabs> createState() => _SmoothTabsState();
}

class _SmoothTabsState extends State<SmoothTabs>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520), value: 1);
  late int _from = widget.index;

  @override
  void didUpdateWidget(SmoothTabs old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _from = old.index;
      // Start after the new tab's first layout, so that work can't eat frames.
      _move.value = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _move.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _move,
    builder: (context, _) {
      final t = Curves.easeInOutCubic.transform(_move.value);
      return Stack(fit: StackFit.expand, children: [
        for (var i = 0; i < widget.children.length; i++)
          _tab(i, t),
      ]);
    },
  );

  Widget _tab(int i, double t) {
    final active = i == widget.index;
    final leaving = i == _from && !active && _move.value < 1;
    final opacity = active
        ? ((t - 0.25) / 0.75).clamp(0.0, 1.0)
        : leaving
        ? (1 - t * 2.5).clamp(0.0, 1.0)
        : 0.0;
    return Offstage(
      offstage: !active && !leaving,
      child: TickerMode(
        enabled: active,
        child: IgnorePointer(
          ignoring: !active,
          child: Opacity(
            opacity: opacity,
            child: FractionalTranslation(
              translation: Offset(0, active ? (1 - t) * 0.035 : 0),
              child: RepaintBoundary(child: widget.children[i]),
            ),
          ),
        ),
      ),
    );
  }
}

/// One-time fade and rise when a widget first appears.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({required this.child, this.order = 0, super.key});

  final Widget child;

  /// Position in a list; later items settle slightly after earlier ones.
  final int order;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0, end: 1),
    duration: Duration(milliseconds: 360 + 70 * order.clamp(0, 6)),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(
          offset: Offset(0, (1 - t) * 24), child: child),
    ),
  );
}
