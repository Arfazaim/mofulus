class AppConfig {
  const AppConfig._();

  /// Override at build/run time with:
  /// `--dart-define=API_BASE_URL=http://localhost:8080`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static String get apiV1BaseUrl {
    final trimmed = apiBaseUrl.endsWith('/')
        ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
        : apiBaseUrl;
    return '$trimmed/api/v1';
  }
}
