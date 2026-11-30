/// Semua konstanta konfigurasi aplikasi.
/// API_BASE_URL diinjeksi lewat --dart-define saat build/run.
library;

class AppConstants {
  AppConstants._();

  static const String apiPrefix = '/api/v1';

  // ignore: do_not_use_environment
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  // ignore: do_not_use_environment
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  /// Menormalkan basis URL dari `--dart-define=API_BASE_URL`:
  /// - Menghapus slash berlebih di akhir
  /// - Menerima nilai lama yang berakhiran `/api` atau `/api/v1`
  /// - Menambahkan [apiPrefix] (`/api/v1`) dari satu konstanta
  static String normalizeApiBaseUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'http://127.0.0.1:8000$apiPrefix';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.endsWith('/api/v1')) {
      trimmed = trimmed.substring(0, trimmed.length - '/api/v1'.length);
    } else if (trimmed.endsWith('/api')) {
      trimmed = trimmed.substring(0, trimmed.length - '/api'.length);
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return '$trimmed$apiPrefix';
  }

  static String get resolvedApiBaseUrl => normalizeApiBaseUrl(apiBaseUrl);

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
