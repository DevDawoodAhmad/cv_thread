class CvTemplateOption {
  const CvTemplateOption({
    required this.id,
    required this.label,
    required this.category,
    required this.supportsPhoto,
  });

  final String id;
  final String label;
  final String category;
  final bool supportsPhoto;
}

const cvTemplateOptions = [
  CvTemplateOption(
    id: 'modern',
    label: 'Modern',
    category: 'Modern',
    supportsPhoto: true,
  ),
  CvTemplateOption(
    id: 'minimal',
    label: 'Minimal',
    category: 'Minimal',
    supportsPhoto: false,
  ),
  CvTemplateOption(
    id: 'classic',
    label: 'Classic',
    category: 'Classic',
    supportsPhoto: true,
  ),
  CvTemplateOption(
    id: 'executive',
    label: 'Executive',
    category: 'Executive',
    supportsPhoto: true,
  ),
  CvTemplateOption(
    id: 'split_sidebar',
    label: 'Split Sidebar',
    category: 'Creative',
    supportsPhoto: true,
  ),
  CvTemplateOption(
    id: 'ats_clean',
    label: 'ATS Clean',
    category: 'Minimal',
    supportsPhoto: false,
  ),
  CvTemplateOption(
    id: 'timeline',
    label: 'Timeline',
    category: 'Creative',
    supportsPhoto: false,
  ),
  CvTemplateOption(
    id: 'photo_header',
    label: 'Photo Header',
    category: 'Creative',
    supportsPhoto: true,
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
