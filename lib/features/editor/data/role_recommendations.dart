class RoleRecommendation {
  const RoleRecommendation({
    required this.category,
    required this.linkLabels,
    required this.phrasePriorities,
    required this.sectionNudges,
    required this.phraseLibraryCategory,
    required this.nudgeStep,
  });

  final String category;
  final List<String> linkLabels;
  final List<String> phrasePriorities;
  final List<String> sectionNudges;
  final String phraseLibraryCategory;
  final int nudgeStep;
}

const _computerRoles = [
  'software',
  'computer science',
  'mobile',
  'android',
  'ios',
  'flutter',
  'app developer',
  'backend',
  'frontend',
  'full stack',
  'programmer',
];

const _electricalRoles = [
  'electrical',
  'electronics',
  'power engineer',
  'embedded systems',
  'instrumentation',
  'control systems',
];

const _designRoles = [
  'ui designer',
  'ux designer',
  'ui/ux',
  'product designer',
  'visual designer',
  'interaction designer',
];

const _dataRoles = [
  'data',
  'analytics',
  'business intelligence',
  'reporting analyst',
  'data scientist',
];

const _operationsRoles = [
  'operations',
  'project coordinator',
  'administrator',
  'generalist',
];

RoleRecommendation recommendRoleAndSkills({
  required String targetRole,
  required Iterable<String> selectedSkills,
}) {
  final role = targetRole.trim().toLowerCase();
  final skills = selectedSkills
      .map((skill) => skill.trim().toLowerCase())
      .where((skill) => skill.isNotEmpty)
      .toSet();

  final roleScores = <String, int>{
    'computer': _score(role, _computerRoles, skills, const [
      'flutter',
      'dart',
      'kotlin',
      'swift',
      'android',
      'ios',
      'api',
      'sql',
      'git',
      'java',
      'python',
    ]),
    'electrical': _score(role, _electricalRoles, skills, const [
      'electrical',
      'electronics',
      'circuit',
      'cad',
      'autocad',
      'matlab',
      'plc',
      'pcb',
      'power systems',
      'embedded',
      'lab',
    ]),
    'design': _score(role, _designRoles, skills, const [
      'figma',
      'prototyping',
      'wireframes',
      'usability',
      'accessibility',
      'user research',
      'interaction design',
    ]),
    'data': _score(role, _dataRoles, skills, const [
      'sql',
      'python',
      'excel',
      'power bi',
      'tableau',
      'statistics',
      'etl',
      'analytics',
    ]),
    'operations': _score(role, _operationsRoles, skills, const [
      'scheduling',
      'documentation',
      'coordination',
      'inventory',
      'process improvement',
      'customer service',
    ]),
  };
  final category = roleScores.entries.reduce(
    (best, candidate) => candidate.value > best.value ? candidate : best,
  );
  final categoryKey = category.value == 0 ? 'operations' : category.key;

  return switch (categoryKey) {
    'computer' => const RoleRecommendation(
      category: 'CS / Mobile / Software',
      linkLabels: ['GitHub', 'LinkedIn', 'Portfolio'],
      phrasePriorities: ['Projects', 'Testing', 'Performance'],
      sectionNudges: ['Show a shipped project with a measurable outcome.'],
      phraseLibraryCategory: 'Mobile Development',
      nudgeStep: 4,
    ),
    'electrical' => const RoleRecommendation(
      category: 'Electrical Engineering',
      linkLabels: ['LinkedIn', 'Lab / CAD Portfolio'],
      phrasePriorities: ['Lab work', 'CAD', 'Safety', 'Testing'],
      sectionNudges: ['Highlight lab, CAD, or safety work with real results.'],
      phraseLibraryCategory: 'Product / General',
      nudgeStep: 4,
    ),
    'design' => const RoleRecommendation(
      category: 'UI / UX Design',
      linkLabels: ['LinkedIn', 'Design Portfolio'],
      phrasePriorities: ['Research', 'Prototyping', 'Accessibility'],
      sectionNudges: ['Add a case study with the user outcome.'],
      phraseLibraryCategory: 'Product / General',
      nudgeStep: 4,
    ),
    'data' => const RoleRecommendation(
      category: 'Data / Analytics',
      linkLabels: ['GitHub', 'LinkedIn', 'Portfolio'],
      phrasePriorities: ['SQL analysis', 'Data quality', 'Reporting'],
      sectionNudges: ['Quantify the scope and impact of your analysis.'],
      phraseLibraryCategory: 'Data & Analytics',
      nudgeStep: 2,
    ),
    _ => const RoleRecommendation(
      category: 'Operations / General',
      linkLabels: ['LinkedIn', 'Portfolio'],
      phrasePriorities: ['Coordination', 'Process improvement', 'Results'],
      sectionNudges: ['Show ownership and measurable process improvements.'],
      phraseLibraryCategory: 'Product / General',
      nudgeStep: 2,
    ),
  };
}

int _score(
  String role,
  List<String> roleKeywords,
  Set<String> selectedSkills,
  List<String> skillKeywords,
) {
  final roleMatches =
      roleKeywords.where(role.contains).length + (role == 'cs' ? 1 : 0);
  final skillMatches = skillKeywords
      .where(
        (keyword) => selectedSkills.any(
          (skill) => skill.contains(keyword) || keyword.contains(skill),
        ),
      )
      .length;
  return roleMatches * 4 + skillMatches;
}
