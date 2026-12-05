/// Build-time configuration.
///
/// Override at build/run time with:
///   flutter run --dart-define=MAL_CLIENT_ID=`your client id`
///
/// There is no built-in MyAnimeList client ID: users paste their own on the
/// Settings page (stored locally in the `settings` table), which takes
/// precedence over these defaults. Without one, metadata lookup is off.
class AppConfig {
  static const String malClientId = String.fromEnvironment('MAL_CLIENT_ID', defaultValue: '');

  static const String malBaseUrl = 'https://api.myanimelist.net/v2';

  /// An episode counts as watched once this fraction of it has been played.
  static const double watchedThreshold = 0.9;
}
