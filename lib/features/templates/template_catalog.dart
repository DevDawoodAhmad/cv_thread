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
    columnCount: 1,
    description: 'Bold top bar, crisp layout',
  ),
  CvTemplateOption(
    id: 'minimal',
    label: 'Minimal',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Quiet type, open space',
  ),
  CvTemplateOption(
    id: 'classic',
    label: 'Classic',
    category: 'Classic',
    supportsPhoto: true,
    columnCount: 1,
    description: 'Centered traditional look',
  ),
  CvTemplateOption(
    id: 'executive',
    label: 'Executive',
    category: 'Executive',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Soft sidebar, structured',
  ),
  CvTemplateOption(
    id: 'split_sidebar',
    label: 'Split Sidebar',
    category: 'Creative',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Accent sidebar, clear flow',
  ),
  CvTemplateOption(
    id: 'ats_clean',
    label: 'ATS Clean',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Scanner-friendly single col',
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
    description: 'Photo-led color banner',
  ),
  CvTemplateOption(
    id: 'software_engineer',
    label: 'Software Engineer',
    category: 'Modern',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Clean technical focus',
  ),
  CvTemplateOption(
    id: 'product_manager',
    label: 'Product Manager',
    category: 'Executive',
    supportsPhoto: false,
    columnCount: 2,
    description: 'Outcome-led sidebar layout',
  ),
  CvTemplateOption(
    id: 'academic_cv',
    label: 'Academic CV',
    category: 'Classic',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Education & research focus',
  ),
  CvTemplateOption(
    id: 'graduate',
    label: 'Graduate',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Entry-level hierarchy',
  ),
  CvTemplateOption(
    id: 'clinical',
    label: 'Clinical',
    category: 'Minimal',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Credentials first',
  ),
  CvTemplateOption(
    id: 'finance',
    label: 'Finance',
    category: 'Executive',
    supportsPhoto: false,
    columnCount: 1,
    description: 'ATS single-col precision',
  ),
  CvTemplateOption(
    id: 'consultant',
    label: 'Consultant',
    category: 'Classic',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Client impact in focus',
  ),
  CvTemplateOption(
    id: 'designer_portfolio',
    label: 'Designer Portfolio',
    category: 'Creative',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Visual accent sidebar',
  ),
  CvTemplateOption(
    id: 'creator_profile',
    label: 'Creator Profile',
    category: 'Creative',
    supportsPhoto: true,
    columnCount: 1,
    description: 'Centered photo hero',
  ),
  CvTemplateOption(
    id: 'engineering',
    label: 'Engineering',
    category: 'Modern',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Chronological timeline',
  ),
  CvTemplateOption(
    id: 'legal',
    label: 'Legal',
    category: 'Classic',
    supportsPhoto: false,
    columnCount: 1,
    description: 'Traditional credentials',
  ),
  CvTemplateOption(
    id: 'project_lead',
    label: 'Project Lead',
    category: 'Modern',
    supportsPhoto: true,
    columnCount: 2,
    description: 'Balanced leadership sidebar',
  ),
  CvTemplateOption(
    id: 'studio_noir', label: 'Noir', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Dark with blue blocks',
  ),
  CvTemplateOption(
    id: 'studio_forest', label: 'Forest', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Deep green with gold',
  ),
  CvTemplateOption(
    id: 'studio_sunburst', label: 'Sunburst', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Bold circles',
  ),
  CvTemplateOption(
    id: 'studio_peach', label: 'Peach', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Soft peach header',
  ),
  CvTemplateOption(
    id: 'studio_violet', label: 'Violet', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Violet point header',
  ),
  CvTemplateOption(
    id: 'studio_clarity', label: 'Clarity', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Centered photo, green titles',
  ),
  CvTemplateOption(
    id: 'studio_clean', label: 'Clean', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Quiet two-column page',
  ),
  CvTemplateOption(
    id: 'studio_meadow', label: 'Meadow', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Soft green and blue corners',
  ),
  CvTemplateOption(
    id: 'studio_mint', label: 'Mint', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Mint splash behind photo',
  ),
  CvTemplateOption(
    id: 'studio_blush', label: 'Blush', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Rose wash in the corner',
  ),
  CvTemplateOption(
    id: 'studio_coral', label: 'Coral', category: 'Creative',
    supportsPhoto: true, columnCount: 2, description: 'Warm coral headings',
  ),
  CvTemplateOption(
    id: 'studio_ledger', label: 'Ledger', category: 'Creative',
    supportsPhoto: true, columnCount: 1, description: 'Single column, roomy',
  ),
];

const cvTemplateLayoutIds = <String, String>{
  'software_engineer': 'modern',
  'product_manager': 'executive',
  'academic_cv': 'classic',
  'graduate': 'ats_clean',
  'clinical': 'minimal',
  'finance': 'ats_clean',
  'consultant': 'classic',
  'designer_portfolio': 'split_sidebar',
  'creator_profile': 'creator_profile',
  'engineering': 'timeline',
  'legal': 'classic',
  'project_lead': 'executive',
};

/// One entry per real design. Alias ids stay valid for saved CVs.
final cvPickerTemplates = [
  ...cvTemplateOptions.where((t) => t.id.startsWith('studio_')),
  ...cvTemplateOptions.where((t) =>
  !t.id.startsWith('studio_') && !cvTemplateLayoutIds.containsKey(t.id)),
];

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