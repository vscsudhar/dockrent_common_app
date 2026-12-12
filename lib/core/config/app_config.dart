class AppConfig {
  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://dockrent-api.ethiodeploy.app/api/v1',
  );

  static const Duration defaultConnectTimeout = Duration(seconds: 15);
  static const Duration defaultReceiveTimeout = Duration(seconds: 30);

  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  AppConfig({
    String? baseUrl,
    this.connectTimeout = defaultConnectTimeout,
    this.receiveTimeout = defaultReceiveTimeout,
  }) : baseUrl = normalizeBaseUrl(
          (baseUrl == null || baseUrl.trim().isEmpty)
              ? _envApiBaseUrl
              : baseUrl,
        );

  static String get apiBaseUrl => normalizeBaseUrl(_envApiBaseUrl);

  static String normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
