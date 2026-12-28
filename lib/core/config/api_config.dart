abstract final class ApiConfig {
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'prod',
  );
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );
  static const String apiKey = String.fromEnvironment(
    'API_KEY',
    defaultValue: '',
  );
  static bool get isDev => appEnv == 'dev';
  static bool get isProd => appEnv == 'prod';

  static const String openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );
  static const String openMeteoApiKey = String.fromEnvironment(
    'OPEN_METEO_API_KEY',
    defaultValue: '',
  );
  static const String city = 'Cusco';
  static const double latitude = -13.5318;
  static const double longitude = -71.9675;
  static const String timezone = 'America/Lima';
}
