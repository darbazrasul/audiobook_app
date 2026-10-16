/// Compile-time configuration.
///
/// Override any value with `--dart-define`, for example:
/// `flutter run --dart-define=USE_LOCAL_API=false --dart-define=API_BASE_URL=https://api.example.com/v1`
abstract final class AppConfig {
  static const String appName = 'Folio';

  /// When true, every API request is answered by [LocalApiInterceptor] from
  /// the JSON bundled in `assets/api/`, so the app works with no backend.
  static const bool useLocalApi = bool.fromEnvironment(
    'USE_LOCAL_API',
    defaultValue: true,
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.folio.local/v1',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Artificial delay applied by the local API so loading states are visible.
  static const Duration localApiLatency = Duration(milliseconds: 350);

  /// How often listening progress is written to disk while playing.
  static const Duration progressSaveInterval = Duration(seconds: 5);
}
