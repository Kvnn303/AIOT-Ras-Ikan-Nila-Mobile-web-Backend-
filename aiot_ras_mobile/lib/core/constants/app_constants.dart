/// Semua konstanta konfigurasi aplikasi.
/// API_BASE_URL diinjeksi lewat --dart-define saat build/run.
library;

class AppConstants {
  AppConstants._();

  // ignore: do_not_use_environment
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  // ignore: do_not_use_environment
  static const bool useMock = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: false,
  );

  /// Versi aplikasi yang ditampilkan di layar Akun.
  static const String appVersion = '1.0.0 (1)';

  /// Interval refresh otomatis daftar kolam dan peringatan (detik).
  static const int pondListRefreshSeconds = 30;

  /// Timeout request HTTP (detik).
  static const int httpTimeoutSeconds = 15;

  /// Nama key token di secure storage.
  static const String tokenKey = 'auth_token';

  /// Nama key user JSON di secure storage.
  static const String userKey = 'auth_user';
}
