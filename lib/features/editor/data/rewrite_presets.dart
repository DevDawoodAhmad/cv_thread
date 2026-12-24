enum BulletRewritePreset { concise, impactFocused }

String rewriteBullet(String content, BulletRewritePreset preset) {
  var rewritten = content.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (rewritten.isEmpty) {
    return rewritten;
  }

  if (preset == BulletRewritePreset.concise) {
    rewritten = rewritten
        .replaceAll(
          RegExp(
            r'\b(successfully|effectively|various)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    rewritten = _rewriteResponsibleFor(rewritten);
    rewritten = _replaceLeading(
      rewritten,
      RegExp(r'^(?:was\s+)?responsible\s+for\b\s*', caseSensitive: false),
      'Managed ',
    );
    rewritten = _replaceLeading(
      rewritten,
      RegExp(r'^worked\s+on\b\s*', caseSensitive: false),
      'Contributed to ',
    );
    rewritten = _replaceLeading(
      rewritten,
      RegExp(r'^helped\s+(?:to\s+)?', caseSensitive: false),
      'Supported ',
    );
    rewritten = _replaceLeading(
      rewritten,
      RegExp(r'^involved\s+in\b\s*', caseSensitive: false),
      'Contributed to ',
    );
    rewritten = rewritten
        .replaceAll(RegExp(r'\bin order to\b', caseSensitive: false), 'to')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return rewritten;
  }

  const actionVerbs = {
    'worked on': 'Contributed to',
    'helped to': 'Supported',
    'helped': 'Supported',
    'used': 'Applied',
    'made': 'Created',
    'did': 'Executed',
    'created': 'Built',
    'developed': 'Engineered',
    'fixed': 'Resolved',
    'wrote': 'Authored',
    'analyzed': 'Evaluated',
  };
  final responsibleRewrite = _rewriteResponsibleFor(rewritten);
  if (responsibleRewrite != rewritten) {
    return responsibleRewrite;
  }
  for (final entry in actionVerbs.entries) {
    final pattern = RegExp(
      '^${RegExp.escape(entry.key)}\\b\\s*',
      caseSensitive: false,
    );
    if (pattern.hasMatch(rewritten)) {
      return rewritten.replaceFirst(pattern, '${entry.value} ');
    }
  }
  return rewritten;
}

String _rewriteResponsibleFor(String value) {
  const gerundToPast = {
    'managing': 'Managed',
    'leading': 'Led',
    'preparing': 'Prepared',
    'coordinating': 'Coordinated',
    'developing': 'Developed',
    'building': 'Built',
    'maintaining': 'Maintained',
    'designing': 'Designed',
    'analyzing': 'Analyzed',
    'creating': 'Created',
    'implementing': 'Implemented',
    'tracking': 'Tracked',
    'supporting': 'Supported',
  };
  final gerund = RegExp(
    r'^(?:was\s+)?responsible\s+for\s+([a-z]+ing)\b\s*',
    caseSensitive: false,
  ).firstMatch(value);
  if (gerund != null) {
    final pastTense = gerundToPast[gerund.group(1)!.toLowerCase()];
    if (pastTense != null) {
      return value.replaceRange(0, gerund.end, '$pastTense ');
    }
  }
  return _replaceLeading(
    value,
    RegExp(r'^(?:was\s+)?responsible\s+for\b\s*', caseSensitive: false),
    'Managed ',
  );
}

String _replaceLeading(String value, RegExp pattern, String replacement) =>
    value.replaceFirst(pattern, replacement);
