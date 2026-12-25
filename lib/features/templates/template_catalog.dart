class CvTemplateOption {
  const CvTemplateOption({
    required this.id,
    required this.label,
    required this.category,
    required this.supportsPhoto,
    required this.columnCount,
    required this.description,
  });

  final String id;
  final String label;
  final String category;
  final bool supportsPhoto;
  final int columnCount;
  final String description;
}

const cvTemplateOptions = [
  CvTemplateOption(
    id: 'modern',
    label: 'Modern',
    category: 'Modern',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Bold header, balanced sidebar',
  ),
  CvTemplateOption(
    id: 'minimal',
    label: 'Minimal',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Quiet type, generous space',
  ),
  CvTemplateOption(
    id: 'classic',
    label: 'Classic',
    category: 'Classic',
    supportsPhoto: true,
    columnCount: 1,
    description: 'Centered, traditional hierarchy',
  ),
  CvTemplateOption(
    id: 'executive',
    label: 'Executive',
    category: 'Executive',
    supportsPhoto: true,
    columnCount: 1,
    description: 'Structured professional detail',
  ),
  CvTemplateOption(
    id: 'split_sidebar',
    label: 'Split Sidebar',
    category: 'Creative',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Sidebar details, main story',
  ),
  CvTemplateOption(
    id: 'ats_clean',
    label: 'ATS Clean',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Plain, scanner-friendly layout',
  ),
  CvTemplateOption(
    id: 'timeline',
    label: 'Timeline',
    category: 'Creative',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Experience-led timeline',
  ),
  CvTemplateOption(
    id: 'photo_header',
    label: 'Photo Header',
    category: 'Creative',
    supportsPhoto: true,
    columnCount: 1,
    description: 'Photo-led color header',
  ),
  CvTemplateOption(
    id: 'software_engineer',
    label: 'Software Engineer',
    category: 'Modern',
    supportsPhoto: false,
    columnCount: 2,
    description: 'Technical skills with a focused profile',
  ),
  CvTemplateOption(
    id: 'product_manager',
    label: 'Product Manager',
    category: 'Executive',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Outcome-led leadership and delivery',
  ),
  CvTemplateOption(
    id: 'academic_cv',
    label: 'Academic CV',
    category: 'Classic',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Formal education and research history',
  ),
  CvTemplateOption(
    id: 'graduate',
    label: 'Graduate',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Clear entry-level experience hierarchy',
  ),
  CvTemplateOption(
    id: 'clinical',
    label: 'Clinical',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Credentials and care experience first',
  ),
  CvTemplateOption(
    id: 'finance',
    label: 'Finance',
    category: 'Executive',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Measured, detail-oriented presentation',
  ),
  CvTemplateOption(
    id: 'consultant',
    label: 'Consultant',
    category: 'Classic',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Client impact and expertise in focus',
  ),
  CvTemplateOption(
    id: 'designer_portfolio',
    label: 'Designer Portfolio',
    category: 'Creative',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Visual profile with a project sidebar',
  ),
  CvTemplateOption(
    id: 'creator_profile',
    label: 'Creator Profile',
    category: 'Creative',
    supportsPhoto: true,
    columnCount: 1,
    description: 'Prominent profile photo and contact block',
  ),
  CvTemplateOption(
    id: 'engineering',
    label: 'Engineering',
    category: 'Modern',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Technical experience in chronological order',
  ),
  CvTemplateOption(
    id: 'legal',
    label: 'Legal',
    category: 'Classic',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Traditional credentials and case experience',
  ),
  CvTemplateOption(
    id: 'project_lead',
    label: 'Project Lead',
    category: 'Modern',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Leadership profile with a balanced sidebar',
  ),
];

const cvTemplateLayoutIds = <String, String>{
  'software_engineer': 'modern',
  'product_manager': 'executive',
  'academic_cv': 'classic',
  'graduate': 'ats_clean',
  'clinical': 'minimal',
  'finance': 'executive',
  'consultant': 'classic',
  'designer_portfolio': 'split_sidebar',
  'creator_profile': 'photo_header',
  'engineering': 'timeline',
  'legal': 'classic',
  'project_lead': 'modern',
};

String cvTemplateLayoutId(String templateId) {
  final layoutId = cvTemplateLayoutIds[templateId] ?? templateId;
  return cvTemplateOptions.any((template) => template.id == layoutId)
      ? layoutId
      : 'modern';
}

CvTemplateOption? cvTemplateOptionForId(String templateId) {
  for (final template in cvTemplateOptions) {
    if (template.id == templateId) {
      return template;
    }
  }
  return null;
}

const templateFilterCategories = [
  'All',
  'Modern',
  'Minimal',
  'Classic',
  'Executive',
  'Creative',
];

bool cvTemplateSupportsPhoto(String templateId) {
  final option = cvTemplateOptionForId(templateId);
  if (option != null) {
    return option.supportsPhoto;
  }
  final layout = cvTemplateOptionForId(cvTemplateLayoutId(templateId));
  return layout?.supportsPhoto ?? false;
}
