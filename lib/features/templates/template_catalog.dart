class CvTemplateOption {
  const CvTemplateOption({
    required this.id,
    required this.label,
    required this.category,
  });

  final String id;
  final String label;
  final String category;
}

const cvTemplateOptions = [
  CvTemplateOption(id: 'modern', label: 'Modern', category: 'Modern'),
  CvTemplateOption(id: 'minimal', label: 'Minimal', category: 'Minimal'),
  CvTemplateOption(id: 'classic', label: 'Classic', category: 'Classic'),
  CvTemplateOption(id: 'executive', label: 'Executive', category: 'Classic'),
];

const templateFilterCategories = ['All', 'Modern', 'Minimal', 'Classic'];
