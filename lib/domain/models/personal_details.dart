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
  });

  final String fullName;
  final String headline;
  final String email;
  final String phone;
  final String location;
  final String summary;
  final String? photoPath;
  final bool includePhoto;
}
