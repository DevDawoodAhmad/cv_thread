import 'package:flutter/material.dart';

/// Brand palette for CV Thread.
///
/// The app uses a cream foundation with juicy, accessible accents.
/// Resume pages remain white so exported documents stay professional.
abstract final class AppColors {
  static const background = Color(0xFFFFF7EA);
  static const surface = Color(0xFFFFFDF8);
  static const raisedSurface = Color(0xFFFFEFD8);
  static const outline = Color(0xFFEBD3B5);

  static const primary = Color(0xFFC2410C);
  static const teal = Color(0xFF8C4A2F);
  static const aiAccent = Color(0xFFB45309);
  static const error = Color(0xFFB4233C);

  static const primaryText = Color(0xFF2D1A14);
  static const secondaryText = Color(0xFF6B4E45);
  static const hintText = Color(0xFF8A6F64);
  static const resumePage = Color(0xFFFFFFFF);

  // Template accents. Each template card can have a recognisable identity.
  static const templateIndigo = Color(0xFF6D3FD1);
  static const templateEmerald = Color(0xFF7A3E2E);
  static const templateBlue = Color(0xFF1565C0);
  static const templateCoral = Color(0xFFD6336C);
  static const templateAmber = Color(0xFFC2410C);
  static const templatePlum = Color(0xFFA21C7A);
}
