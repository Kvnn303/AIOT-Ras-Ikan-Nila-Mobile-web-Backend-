/// Hierarki exception aplikasi dengan pesan Bahasa Indonesia.
library;

sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// 401 — token tidak valid / kedaluwarsa.
class UnauthorizedException extends AppException {
  const UnauthorizedException()
    : super('Sesi habis. Silakan masuk kembali.');
}

/// 403 — tidak punya izin.
class ForbiddenException extends AppException {
  const ForbiddenException() : super('Akses ditolak.');
}

/// 422 — validasi gagal dari server.
class ValidationException extends AppException {
  const ValidationException(super.message, {this.errors});
  final Map<String, List<String>>? errors;
}

/// 429 — terlalu banyak permintaan.
class TooManyRequestsException extends AppException {
  const TooManyRequestsException()
    : super('Terlalu banyak percobaan. Coba lagi nanti.');
}

/// Galat jaringan / tidak ada koneksi.
class NetworkException extends AppException {
  const NetworkException()
    : super('Tidak dapat terhubung ke server. Periksa koneksi internet.');
}

/// Timeout.
class TimeoutException extends AppException {
  const TimeoutException() : super('Waktu permintaan habis. Coba lagi.');
}

/// Galat server 5xx.
class ServerException extends AppException {
  const ServerException([String? detail])
    : super(detail ?? 'Terjadi kesalahan pada server.');
}

/// Galat tak terduga lainnya.
class UnknownException extends AppException {
  const UnknownException([String? detail])
    : super(detail ?? 'Terjadi kesalahan yang tidak diketahui.');
}
