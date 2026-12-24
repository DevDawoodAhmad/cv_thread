import '../../../domain/models/resume_editor_data.dart';

class BracketPlaceholder {
  const BracketPlaceholder({
    required this.sectionType,
    required this.sectionTitle,
    required this.token,
  });

  final String sectionType;
  final String sectionTitle;
  final String token;
}

class BracketPlaceholderFinder {
  const BracketPlaceholderFinder();

  static final _bracketPattern = RegExp(r'\[([^\[\]\r\n]{1,48})\]');
  static final _placeholderWord = RegExp(
    r'\b(x|hours?|metrics?|numbers?|values?|insert|company|role|skill|'
    r'result|outcome|amount|percent(age)?|project|tool|date|name)\b',
    caseSensitive: false,
  );

  List<BracketPlaceholder> find(ResumeEditorData data) {
    final placeholders = <BracketPlaceholder>[];
    for (final section in data.forOutput.sections) {
      for (final item in section.entries) {
        final content = [
          item.entry.title,
          item.entry.subtitle ?? '',
          item.entry.location ?? '',
          for (final bullet in item.bullets) bullet.content,
        ];
        for (final value in content) {
          for (final match in _bracketPattern.allMatches(value)) {
            final token = match.group(1)!.trim();
            if (_placeholderWord.hasMatch(token)) {
              placeholders.add(
                BracketPlaceholder(
                  sectionType: section.section.type,
                  sectionTitle: section.section.title,
                  token: match.group(0)!,
                ),
              );
            }
          }
        }
      }
    }
    return List.unmodifiable(placeholders);
  }

  static bool containsPlaceholder(String value) {
    return _matches(value).isNotEmpty;
  }

  static String? replaceFirst(String value, String replacement) {
    final matches = _matches(value);
    if (matches.isEmpty) {
      return null;
    }
    final match = matches.first;
    final suffix = value.substring(match.end).trimLeft();
    final trimmedReplacement = replacement.trimRight();
    final replacementEndsWithPunctuation =
        trimmedReplacement.isNotEmpty &&
        '.!?'.contains(trimmedReplacement[trimmedReplacement.length - 1]);
    final suffixStartsWithSamePunctuation =
        trimmedReplacement.isNotEmpty &&
        suffix.isNotEmpty &&
        suffix[0] == trimmedReplacement[trimmedReplacement.length - 1];
    final valueToInsert =
        replacementEndsWithPunctuation && suffixStartsWithSamePunctuation
        ? trimmedReplacement.substring(0, trimmedReplacement.length - 1)
        : replacement;
    return value.replaceRange(match.start, match.end, valueToInsert);
  }

  static List<RegExpMatch> _matches(String value) {
    return _bracketPattern
        .allMatches(value)
        .where((match) => _placeholderWord.hasMatch(match.group(1)!.trim()))
        .toList(growable: false);
  }
}
