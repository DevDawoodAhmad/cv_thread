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
];

const templateFilterCategories = [
  'All',
  'Modern',
  'Minimal',
  'Classic',
  'Executive',
  'Creative',
];

bool cvTemplateSupportsPhoto(String templateId) {
  for (final template in cvTemplateOptions) {
    if (template.id == templateId) {
      return template.supportsPhoto;
    }
  }
  return false;
}
