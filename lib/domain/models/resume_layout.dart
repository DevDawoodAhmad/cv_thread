import 'dart:convert';

/// Per-resume adjustments made on the preview screen.
/// Every default leaves a template looking as it was designed.
class ResumeLayout {
  const ResumeLayout({
    this.textScale = 1,
    this.lineGap = 0,
    this.sectionSpacing = 1,
    this.pageMargin = 1,
    this.photoScale = 1,
    this.linksAsNames = false,
    this.linkNames = const {},
    this.showPageNumbers = true,
  });

  static const minTextScale = 0.8, maxTextScale = 1.3;
  static const minLineGap = 0.0, maxLineGap = 4.0;
  static const minSectionSpacing = 0.4, maxSectionSpacing = 2.4;
  static const minPageMargin = 0.6, maxPageMargin = 1.5;
  static const minPhotoScale = 0.7, maxPhotoScale = 1.8;

  /// Multiplies every font size.
  final double textScale;

  /// Extra points between wrapped lines.
  final double lineGap;

  /// Multiplies the space above each section.
  final double sectionSpacing;

  /// Multiplies the page margins.
  final double pageMargin;

  /// Multiplies the diameter of the profile photo circle.
  final double photoScale;

  /// True shows an icon and a clickable name instead of the web address.
  final bool linksAsNames;

  /// Custom clickable text, keyed by link label (for example "LinkedIn").
  final Map<String, String> linkNames;

  /// The "Page 1" line at the bottom of each PDF page.
  final bool showPageNumbers;

  ResumeLayout copyWith({
    double? textScale,
    double? lineGap,
    double? sectionSpacing,
    double? pageMargin,
    double? photoScale,
    bool? linksAsNames,
    Map<String, String>? linkNames,
    bool? showPageNumbers,
  }) {
    return ResumeLayout(
      textScale: textScale ?? this.textScale,
      lineGap: lineGap ?? this.lineGap,
      sectionSpacing: sectionSpacing ?? this.sectionSpacing,
      pageMargin: pageMargin ?? this.pageMargin,
      photoScale: photoScale ?? this.photoScale,
      linksAsNames: linksAsNames ?? this.linksAsNames,
      linkNames: linkNames ?? this.linkNames,
      showPageNumbers: showPageNumbers ?? this.showPageNumbers,
    );
  }

  String encode() => jsonEncode({
    'textScale': textScale,
    'lineGap': lineGap,
    'sectionSpacing': sectionSpacing,
    'pageMargin': pageMargin,
    'photoScale': photoScale,
    'linksAsNames': linksAsNames,
    'linkNames': linkNames,
    'showPageNumbers': showPageNumbers,
  });

  /// Missing or damaged settings fall back to the defaults.
  static ResumeLayout decode(String? source) {
    if (source == null || source.isEmpty) {
      return const ResumeLayout();
    }
    try {
      final map = jsonDecode(source);
      if (map is! Map) {
        return const ResumeLayout();
      }
      double number(String key, double fallback, double min, double max) {
        final value = map[key];
        return value is num
            ? value.toDouble().clamp(min, max).toDouble()
            : fallback;
      }

      final names = map['linkNames'];
      return ResumeLayout(
        textScale: number('textScale', 1, minTextScale, maxTextScale),
        lineGap: number('lineGap', 0, minLineGap, maxLineGap),
        sectionSpacing: number(
          'sectionSpacing',
          1,
          minSectionSpacing,
          maxSectionSpacing,
        ),
        pageMargin: number('pageMargin', 1, minPageMargin, maxPageMargin),
        photoScale: number('photoScale', 1, minPhotoScale, maxPhotoScale),
        linksAsNames: map['linksAsNames'] == true,
        showPageNumbers: map['showPageNumbers'] != false,
        linkNames: {
          if (names is Map)
            for (final item in names.entries)
              if (item.value is String) '${item.key}': item.value as String,
        },
      );
    } on FormatException {
      return const ResumeLayout();
    }
  }
}
