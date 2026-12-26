import 'package:flutter/widgets.dart';

/// Icon and default clickable text for a professional link.
///
/// The icons come from Font Awesome Free. Keep them as `const IconData`:
/// Flutter removes unused glyphs from release builds, and the PDF uses the
/// same font files.
class LinkBrand {
  const LinkBrand(this.name, this.icon);

  final String name;
  final IconData icon;

  static const _brands = 'FaBrands';
  static const _solid = 'FaSolid';

  static const linkedIn = LinkBrand(
    'LinkedIn',
    IconData(0xf08c, fontFamily: _brands),
  );
  static const gitHub = LinkBrand(
    'GitHub',
    IconData(0xf09b, fontFamily: _brands),
  );
  static const googleDrive = LinkBrand(
    'Google Drive',
    IconData(0xf3aa, fontFamily: _brands),
  );
  static const behance = LinkBrand(
    'Behance',
    IconData(0xf1b4, fontFamily: _brands),
  );
  static const dribbble = LinkBrand(
    'Dribbble',
    IconData(0xf17d, fontFamily: _brands),
  );
  static const portfolio = LinkBrand(
    'Portfolio',
    IconData(0xf0ac, fontFamily: _solid),
  );
  static const labPortfolio = LinkBrand(
    'Lab / CAD Portfolio',
    IconData(0xf0c3, fontFamily: _solid),
  );
  static const designPortfolio = LinkBrand(
    'Design Portfolio',
    IconData(0xf53f, fontFamily: _solid),
  );

  /// The address wins over the field name, so a Drive link typed into
  /// "Portfolio" gets the Drive icon.
  static LinkBrand of(String label, String url) {
    final host = webAddress(url)?.host.toLowerCase() ?? '';
    bool on(String domain) => host == domain || host.endsWith('.$domain');
    if (on('drive.google.com')) return googleDrive;
    if (on('linkedin.com')) return linkedIn;
    if (on('github.com')) return gitHub;
    if (on('behance.net')) return behance;
    if (on('dribbble.com')) return dribbble;
    return switch (label) {
      'LinkedIn' => linkedIn,
      'GitHub' => gitHub,
      'Lab / CAD Portfolio' => labPortfolio,
      'Design Portfolio' => designPortfolio,
      _ => portfolio,
    };
  }

  /// Null when the text is not a usable web address.
  static Uri? webAddress(String value) {
    final text = value.trim();
    if (text.isEmpty || text.contains(' ')) {
      return null;
    }
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    final valid =
        uri != null &&
            (uri.scheme == 'http' || uri.scheme == 'https') &&
            uri.host.contains('.');
    return valid ? uri : null;
  }
}
