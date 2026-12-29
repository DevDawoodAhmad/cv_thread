/// Colours shared by the on-screen preview and the PDF (0xAARRGGBB).
class StudioStyle {
  const StudioStyle(this.label, this.page, this.ink, this.accent, this.shape);
  final String label;
  final int page, ink, accent;
  final String shape; // block, arch, circles, peach, triangle

  String get photoShape {
    if (shape == 'arch') return 'arch';
    const round = ['triangle', 'squares', 'corner'];
    return round.contains(shape) || label == 'Clean' ? 'circle' : 'square';
  }
}

const studioStyles = <String, StudioStyle>{
  'studio_noir': StudioStyle('Noir', 0xFF08080A, 0xFFF4F4F5, 0xFF1677FF, 'block'),
  'studio_forest': StudioStyle('Forest', 0xFF1B6B50, 0xFFFFFFFF, 0xFFFFC866, 'arch'),
  'studio_sunburst': StudioStyle('Sunburst', 0xFFF3F3F3, 0xFF141414, 0xFFF5A300, 'circles'),
  'studio_peach': StudioStyle('Peach', 0xFFFFFFFF, 0xFF1F1A17, 0xFFF4B183, 'peach'),
  'studio_violet': StudioStyle('Violet', 0xFFFAF9FF, 0xFF17151F, 0xFF7857D9, 'triangle'),
  'studio_clarity': StudioStyle('Clarity', 0xFFFFFFFF, 0xFF17201B, 0xFF19A64A, 'squares'),
  'studio_clean': StudioStyle('Clean', 0xFFFFFFFF, 0xFF202124, 0xFF1565C0, 'plain'),
  'studio_meadow': StudioStyle('Meadow', 0xFFFFFFFF, 0xFF1E241C, 0xFF5E8C31, 'corner'),
  'studio_mint': StudioStyle('Mint', 0xFFF4F4F8, 0xFF191B22, 0xFF12B886, 'splash'),
  'studio_blush': StudioStyle('Blush', 0xFFF8F6F5, 0xFF241D1F, 0xFFC2496B, 'blush'),
  'studio_coral': StudioStyle('Coral', 0xFFFFFFFF, 0xFF26201F, 0xFFE4572E, 'plain'),
  'studio_ledger': StudioStyle('Ledger', 0xFFF5F5F5, 0xFF121212, 0xFF5F6368, 'single'),
};