import 'package:flutter/material.dart';

/// Lays Blink over the app for a moment at startup and blinks its eye twice.
/// Drawn in Flutter, so it works on every Android version.
class BlinkIntro extends StatefulWidget {
  const BlinkIntro({required this.child, super.key});

  final Widget child;

  @override
  State<BlinkIntro> createState() => _BlinkIntroState();
}

class _BlinkIntroState extends State<BlinkIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
    // Keeps the blink visible when the phone has animations turned down.
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _controller.forward();
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 1 is a fully open eye. Each blink closes and reopens it.
  double _eyeOpen(double t) {
    for (final start in const [0.22, 0.52]) {
      const length = 0.18;
      if (t >= start && t <= start + length) {
        final half = ((t - start) / length - 0.5).abs() * 2;
        return 0.08 + 0.92 * half;
      }
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_done)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              return Opacity(
                opacity: t < 0.86 ? 1 : ((1 - t) / 0.14).clamp(0.0, 1.0),
                child: ColoredBox(
                  color: const Color(0xFFFFEFD8),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 288,
                      child: CustomPaint(painter: _BlinkPainter(_eyeOpen(t))),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _BlinkPainter extends CustomPainter {
  const _BlinkPainter(this.eyeOpen);

  final double eyeOpen;

  static const _ink = Color(0xFF2D1A14);
  static const _gold = Color(0xFFF59E0B);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 1024);
    canvas.translate(512, 512);
    canvas.scale(0.74);
    canvas.translate(-512, -462);

    Paint fill(Color color) => Paint()..color = color;
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    Paint gradient(Color a, Color b, Offset from, Offset to) => Paint()
      ..shader = LinearGradient(colors: [a, b])
          .createShader(Rect.fromPoints(from, to));

    // Shadow and body.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(524, 838), width: 524, height: 68),
      fill(const Color(0x24C2410C)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(512, 214)
        ..cubicTo(708, 214, 812, 352, 812, 540)
        ..lineTo(812, 760)
        ..quadraticBezierTo(812, 810, 762, 810)
        ..lineTo(512, 810)
        ..cubicTo(326, 810, 212, 688, 212, 512)
        ..cubicTo(212, 336, 326, 214, 512, 214)
        ..close(),
      fill(const Color(0xFFE35A10)),
    );

    // Eye, squashed around its centre to blink.
    canvas.save();
    canvas.translate(570, 470);
    canvas.scale(1, eyeOpen);
    canvas.translate(-570, -470);
    canvas.drawCircle(const Offset(570, 470), 112, fill(Colors.white));
    canvas.drawCircle(const Offset(598, 470), 58, fill(_ink));
    canvas.drawCircle(const Offset(615, 446), 17, fill(Colors.white));
    canvas.restore();

    canvas.drawPath(
      Path()
        ..moveTo(380, 650)
        ..quadraticBezierTo(500, 726, 622, 650),
      stroke(_ink, 42),
    );

    // Graduation cap.
    canvas.drawPath(
      Path()
        ..moveTo(346, 250)
        ..lineTo(512, 310)
        ..lineTo(678, 250)
        ..lineTo(678, 342)
        ..quadraticBezierTo(512, 286, 346, 342)
        ..close(),
      fill(_ink),
    );
    canvas.drawPath(
      Path()
        ..moveTo(512, 110)
        ..lineTo(820, 218)
        ..lineTo(512, 326)
        ..lineTo(204, 218)
        ..close(),
      gradient(const Color(0xFF6B3A28), _ink, const Offset(300, 218),
          const Offset(720, 218)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(512, 214)
        ..quadraticBezierTo(660, 214, 754, 246)
        ..lineTo(754, 372),
      stroke(_gold, 20),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(512, 214), width: 52, height: 36),
      fill(_gold),
    );
    canvas.drawPath(
      Path()
        ..moveTo(736, 362)
        ..lineTo(772, 362)
        ..lineTo(794, 450)
        ..quadraticBezierTo(754, 470, 714, 450)
        ..close(),
      gradient(const Color(0xFFFFC857), const Color(0xFFE08600),
          const Offset(714, 406), const Offset(794, 406)),
    );
  }

  @override
  bool shouldRepaint(_BlinkPainter old) => old.eyeOpen != eyeOpen;
}