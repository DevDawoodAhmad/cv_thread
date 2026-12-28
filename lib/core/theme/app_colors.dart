import 'package:flutter/material.dart';

/// Brand palette for CV Thread.
///
/// The app uses a midnight-indigo foundation with vivid, accessible accents.
/// Resume pages remain white so exported documents stay professional.
abstract final class AppColors {
  static const background = Color(0xFF0B1020);
  static const surface = Color(0xFF141B2D);
  static const raisedSurface = Color(0xFF1C2740);
  static const outline = Color(0xFF34415F);

  static const primary = Color(0xFF9B8CFF);
  static const teal = Color(0xFF24C8B5);
  static const aiAccent = Color(0xFFFFC857);
  static const error = Color(0xFFFF7185);

  static const primaryText = Color(0xFFF5F6FF);
  static const secondaryText = Color(0xFFB5BED5);
  static const hintText = Color(0xFF8793B0);
  static const resumePage = Color(0xFFFFFFFF);

  // Template accents. Each template card can have a recognisable identity.
  static const templateIndigo = Color(0xFF6558D3);
  static const templateEmerald = Color(0xFF16866B);
  static const templateBlue = Color(0xFF2676C9);
  static const templateCoral = Color(0xFFD65D52);
  static const templateAmber = Color(0xFFB7791F);
  static const templatePlum = Color(0xFF9855A5);
}
