import 'package:flutter/painting.dart';

import 'template_catalog.dart';

/// A different colour for every template in the pickers, skipping greens.
Color templateTint(String templateId) {
  final i = cvPickerTemplates.indexWhere((t) => t.id == templateId);
  var hue = ((i < 0 ? 0 : i) * 137.5) % 270;
  if (hue >= 75) hue += 90;
  return HSLColor.fromAHSL(1, hue, 0.66, 0.36).toColor();
}
