import 'package:flutter/material.dart';

/// A glossy gem tile: deep gradient, liquid highlight and coloured glow.
class JewelIcon extends StatelessWidget {
  const JewelIcon(this.icon, {this.size = 48, super.key});

  final IconData icon;
  final double size;

  static const _gems = [
    [Color(0xFFFF9A5A), Color(0xFFC2410C)], // amber fire
    [Color(0xFFFF7BA9), Color(0xFFB4235C)], // ruby
    [Color(0xFFB58CFF), Color(0xFF5B2FC4)], // amethyst
    [Color(0xFF6CC6FF), Color(0xFF1259B8)], // sapphire
    [Color(0xFFFFD36A), Color(0xFFB26A00)], // topaz
  ];

  @override
  Widget build(BuildContext context) {
    final gem = _gems[icon.codePoint % _gems.length];
    final radius = BorderRadius.circular(size * 0.34);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gem,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: gem.last.withValues(alpha: 0.35),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // The curved "liquid" shine across the top half.
            Positioned(
              top: -size * 0.42,
              left: -size * 0.2,
              right: -size * 0.2,
              height: size * 0.9,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(
                    Radius.elliptical(size, size * 0.5),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.6),
                      Colors.white.withValues(alpha: 0.08),
                    ],
                  ),
                ),
              ),
            ),
            Icon(icon, color: Colors.white, size: size * 0.54),
          ],
        ),
      ),
    );
  }
}