import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';

/// HTTP client terpusat. Menangani:
/// - Base URL dari --dart-define
/// - Header Accept + Authorization
/// - Interceptor 401 → hapus token → lempar UnauthorizedException
/// - Mapping status code → AppException
class ApiClient {
  ApiClient({
    FlutterSecureStorage? storage,
    Dio? dio,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _dio = dio ?? _buildDio();

  final FlutterSecureStorage _storage;
  final Dio _dio;

  static Dio _buildDio() {
    final d = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: AppConstants.httpTimeoutSeconds),
        receiveTimeout: const Duration(seconds: AppConstants.httpTimeoutSeconds),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
    return d;
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Future<Map<String, String>> _authHeaders() async {
    final token = await _storage.read(key: AppConstants.tokenKey);
    if (token == null || token.isEmpty) return {};
    return {'Authorization': 'Bearer $token'};
  }

  AppException _mapError(Object e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        return const TimeoutException();
      }
      if (e.type == DioExceptionType.connectionError) {
        return const NetworkException();
      }
      final status = e.response?.statusCode;
      if (status == 401) return const UnauthorizedException();
      if (status == 403) return const ForbiddenException();
      if (status == 422) {
        final data = e.response?.data;
        String msg = 'Data tidak valid.';
        Map<String, List<String>>? errors;
        if (data is Map) {
          msg = (data['message'] as String?) ?? msg;
          final raw = data['errors'];
          if (raw is Map) {
            errors = raw.map(
              (k, v) => MapEntry(
                k.toString(),
                (v as List).map((x) => x.toString()).toList(),
              ),
            );
          }
        }
        return ValidationException(msg, errors: errors);
      }
      if (status == 429) return const TooManyRequestsException();
      if (status != null && status >= 500) {
        final msg =
            (e.response?.data is Map)
                ? (e.response!.data['message'] as String?)
                : null;
        return ServerException(msg);
      }
    }
    return UnknownException(e.toString());
  }

  /// Simpan token ke secure storage.
  Future<void> saveToken(String token) async {
    await _storage.write(key: AppConstants.tokenKey, value: token);
  }

  /// Hapus token (logout / 401).
  Future<void> clearToken() async {
    await _storage.delete(key: AppConstants.tokenKey);
    await _storage.delete(key: AppConstants.userKey);
  }

  /// Baca token (untuk cek sesi saat startup).
  Future<String?> readToken() => _storage.read(key: AppConstants.tokenKey);

  // ── HTTP Methods ─────────────────────────────────────────────────────────

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    try {
      final headers =
          requiresAuth ? await _authHeaders() : <String, String>{};
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: Options(headers: headers),
      );
      return response.data;
    } catch (e) {
      final ex = _mapError(e);
      if (ex is UnauthorizedException) await clearToken();
      throw ex;
    }
  }

  Future<dynamic> post(
    String path, {
    required Map<String, dynamic> body,
    bool requiresAuth = false,
  }) async {
    try {
      final headers =
          requiresAuth ? await _authHeaders() : <String, String>{};
      final response = await _dio.post<dynamic>(
        path,
        data: jsonEncode(body),
        options: Options(headers: headers),
      );
      return response.data;
    } catch (e) {
      final ex = _mapError(e);
      if (ex is UnauthorizedException) await clearToken();
      throw ex;
    }
  }

  Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    try {
      final headers =
          requiresAuth ? await _authHeaders() : <String, String>{};
      final response = await _dio.patch<dynamic>(
        path,
        data: body != null ? jsonEncode(body) : null,
        options: Options(headers: headers),
      );
      return response.data;
    } catch (e) {
      final ex = _mapError(e);
      if (ex is UnauthorizedException) await clearToken();
      throw ex;
    }
  }
}
