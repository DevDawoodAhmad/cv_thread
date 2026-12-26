import '../../../domain/models/bullet.dart';
import '../../../domain/models/personal_details.dart';
import '../../../domain/models/resume_date_format.dart';
import '../../export/services/bracket_placeholder_finder.dart';
import '../../../domain/models/resume_editor_data.dart';

class AtsCheck {
  const AtsCheck({
    required this.title,
    required this.detail,
    required this.passed,
    required this.points,
    required this.maximumPoints,
    required this.suggestion,
    this.sectionType = 'personal',
  });

  final String title;
  final String detail;
  final bool passed;
  final int points;
  final int maximumPoints;
  final String suggestion;
  final String sectionType;
}

class AtsReport {
  AtsReport(List<AtsCheck> checks, {this.warnings = const []})
      : checks = List.unmodifiable(checks),
        score = checks.fold<int>(0, (total, check) => total + check.points),
        maximumScore = checks.fold<int>(
          0,
              (total, check) => total + check.maximumPoints,
        );

  final List<AtsCheck> checks;
  final List<String> warnings;
  final int score;
  final int maximumScore;

  List<AtsCheck> get suggestions =>
      checks.where((check) => !check.passed).toList(growable: false);
}

class AtsChecker {
  const AtsChecker();

  AtsReport evaluate(ResumeEditorData data) {
    final visibleSections = data.forOutput.sections;
    final personal = _section(visibleSections, 'personal');
    final personalEntry = personal == null || personal.entries.isEmpty
        ? null
        : personal.entries.first;
    final name = personalEntry?.entry.title.trim() ?? '';
    final personalBullets = [
      for (final section in visibleSections)
        if (section.section.type.toLowerCase() == 'personal')
          for (final entry in section.entries) ...entry.bullets,
    ];
    final contactText = personalBullets
        .map((bullet) => bullet.content)
        .join(' ');
    final emailValid = RegExp(
      r'\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b',
      caseSensitive: false,
    ).hasMatch(contactText);
    final phoneDigits = _labelValue(
      personalBullets,
      'Phone:',
    ).replaceAll(RegExp(r'\D'), '');
    final location = personalEntry?.entry.location?.trim() ?? '';

    final experience = _hasEntries(visibleSections, 'experience');
    final education = _hasEntries(visibleSections, 'education');
    final skills = _hasEntries(visibleSections, 'skills');
    final bullets = <Bullet>[
      for (final section in visibleSections)
        if (section.section.type.toLowerCase() != 'personal')
          for (final entry in section.entries) ...entry.bullets,
    ];
    final longEnoughBullets = bullets
        .where((bullet) => bullet.content.trim().length >= 30)
        .length;
    final strongVerbBullets = bullets
        .where((bullet) => _startsWithStrongVerb(bullet.content))
        .length;
    final quantifiedBullets = bullets
        .where((bullet) => _containsMetric(bullet.content))
        .length;

    final report = <AtsCheck>[
      _check(
        title: 'Full name',
        detail: 'A clear name is present in Personal details.',
        passed: name.isNotEmpty && name.toLowerCase() != 'your name',
        points: 8,
        suggestion: 'Add your full name in the Personal section.',
      ),
      _check(
        title: 'Email address',
        detail: 'A usable email address appears in your contact details.',
        passed: emailValid,
        points: 8,
        suggestion:
        'Add a valid email address (for example, name@example.com).',
      ),
      _check(
        title: 'Phone number',
        detail: 'A phone number with at least seven digits is present.',
        passed: phoneDigits.length >= 7,
        points: 5,
        suggestion: 'Add a phone number with your area or country code.',
      ),
      _check(
        title: 'Location',
        detail: 'Your location is included with your contact details.',
        passed: location.isNotEmpty,
        points: 4,
        suggestion: 'Add your city, region, or preferred work location.',
      ),
      _check(
        title: 'Experience section',
        detail: 'At least one experience entry has a title.',
        passed: experience,
        points: 10,
        suggestion: 'Add at least one relevant role to Experience.',
        sectionType: 'experience',
      ),
      _check(
        title: 'Education section',
        detail: 'At least one education entry has a title.',
        passed: education,
        points: 8,
        suggestion: 'Add a degree, course, or other relevant education.',
        sectionType: 'education',
      ),
      _check(
        title: 'Skills section',
        detail: 'At least one skill is listed.',
        passed: skills,
        points: 7,
        suggestion: 'Add role-relevant skills using concise keywords.',
        sectionType: 'skills',
      ),
      _check(
        title: 'Achievement bullets',
        detail: 'Three or more bullets describe your experience or projects.',
        passed: bullets.length >= 3,
        points: 10,
        suggestion: 'Add at least three concise achievement bullets.',
        sectionType: 'experience',
      ),
      _check(
        title: 'Bullet detail',
        detail: 'At least two bullets provide enough context (30+ characters).',
        passed: longEnoughBullets >= 2,
        points: 10,
        suggestion:
        'Expand short bullets with the action, context, and outcome.',
        sectionType: 'experience',
      ),
      _check(
        title: 'Strong action verbs',
        detail: 'At least two bullets begin with a strong action verb.',
        passed: strongVerbBullets >= 2,
        points: 15,
        suggestion:
        'Start at least two bullets with verbs such as Built, Led, Improved, or Integrated.',
        sectionType: 'experience',
      ),
      _check(
        title: 'Quantified impact',
        detail: 'At least one bullet includes a measurable result.',
        passed: quantifiedBullets >= 1,
        points: 15,
        suggestion:
        'Add a real number, percentage, time, or scale to show your impact.',
        sectionType: 'experience',
      ),
    ];
    return AtsReport(report, warnings: _warnings(data, personalBullets, bullets));
  }

  List<String> _warnings(
      ResumeEditorData data,
      List<Bullet> personalBullets,
      List<Bullet> bullets,
      ) {
    final warnings = <String>[];
    final placeholders = const BracketPlaceholderFinder().find(data).length;
    if (placeholders > 0) {
      warnings.add('Unfilled [bracket] placeholders: $placeholders.');
    }
    final short = bullets
        .where((bullet) => bullet.content.trim().length < 12)
        .length;
    if (short > 0) {
      warnings.add('Very short or unclear bullets: $short.');
    }
    if (_labelValue(personalBullets, 'Summary:').isEmpty) {
      warnings.add('Your summary is empty.');
    }
    for (final label in professionalLinkLabels) {
      final value = _labelValue(personalBullets, '$label:');
      if (value.isNotEmpty && (value.contains(' ') || !value.contains('.'))) {
        warnings.add('The $label link does not look like a web address.');
      }
    }
    for (final section in data.forOutput.sections) {
      for (final item in section.entries) {
        final start = ResumeDateFormat.parse(item.entry.startDate);
        final end = ResumeDateFormat.parse(item.entry.endDate);
        if (!item.entry.isCurrent &&
            start != null &&
            end != null &&
            end.isBefore(start)) {
          warnings.add('"${item.entry.title}" ends before it starts.');
        }
      }
    }
    return warnings;
  }

  AtsCheck _check({
    required String title,
    required String detail,
    required bool passed,
    required int points,
    required String suggestion,
    String sectionType = 'personal',
  }) {
    return AtsCheck(
      title: title,
      detail: detail,
      passed: passed,
      points: passed ? points : 0,
      maximumPoints: points,
      suggestion: suggestion,
      sectionType: sectionType,
    );
  }

  bool _hasEntries(List<ResumeEditorSection> sections, String type) {
    final section = _section(sections, type);
    return section?.entries.any(
          (entry) => entry.entry.title.trim().isNotEmpty,
    ) ??
        false;
  }

  ResumeEditorSection? _section(
      List<ResumeEditorSection> sections,
      String type,
      ) {
    for (final section in sections) {
      if (section.section.type.toLowerCase() == type) {
        return section;
      }
    }
    return null;
  }

  String _labelValue(List<Bullet> bullets, String label) {
    for (final bullet in bullets) {
      if (bullet.content.toLowerCase().startsWith(label.toLowerCase())) {
        return bullet.content.substring(label.length).trim();
      }
    }
    return '';
  }

  bool _startsWithStrongVerb(String content) {
    return RegExp(
      r'^\s*(built|led|improved|designed|developed|implemented|delivered|optimized|automated|analyzed|launched|increased|reduced|managed|created|coordinated|engineered|streamlined|deployed|strengthened|accelerated|achieved|resolved|maintained|established|generated|mentored|introduced|migrated|tested|secured|integrated|collaborated|configured|conducted|drove|executed|spearheaded|organized|planned|prepared|produced|researched|supported|trained|wrote|authored|refactored|debugged|monitored|negotiated|supervised|taught|upgraded|validated|presented|translated)\b',
      caseSensitive: false,
    ).hasMatch(content);
  }

  bool _containsMetric(String content) {
    return RegExp(
      r'\b\d+(?:[.,]\d+)?\s*(?:%|percent|k|m|million|billion|users|customers|hours|days|weeks|months|years)?\b',
      caseSensitive: false,
    ).hasMatch(content);
  }
}
