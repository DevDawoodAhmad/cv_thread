const professionalLinkLabels = [
  'GitHub',
  'LinkedIn',
  'Portfolio',
  'Lab / CAD Portfolio',
  'Design Portfolio',
];

class PersonalDetails {
  const PersonalDetails({
    required this.fullName,
    required this.headline,
    required this.email,
    required this.phone,
    required this.location,
    required this.summary,
    this.photoPath,
    this.includePhoto = false,
    this.professionalLinks = const {},
  });

  final String fullName;
  final String headline;
  final String email;
  final String phone;
  final String location;
  final String summary;
  final String? photoPath;
  final bool includePhoto;
  final Map<String, String> professionalLinks;
}
