abstract final class AppConfig {
  static const appName = 'Skill Studio';
  static const privacyPolicyUrl =
      'https://sites.google.com/view/skill-studio-privacy';
  static const supportEmail = 'skillstudio@gmail.com';
  static const playStoreRatingUrl = String.fromEnvironment(
    'PLAY_STORE_RATING_URL',
    defaultValue: '',
  );

  static Uri? get playStoreRatingUri {
    final uri = Uri.tryParse(playStoreRatingUrl.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'play.google.com' ||
        !uri.path.startsWith('/store/apps/details') ||
        uri.queryParameters['id']?.trim().isNotEmpty != true) {
      return null;
    }
    return uri;
  }
}
