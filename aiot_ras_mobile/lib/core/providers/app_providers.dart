import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/errors/app_exception.dart';
import '../../core/mock/mock_repositories.dart';
import '../../core/network/api_client.dart';
import '../../features/alerts/data/alert_repository.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/user_model.dart';
import '../../features/pond/data/pond_repository.dart';
import '../../features/readings/data/reading_repository.dart';

// ── Core providers ────────────────────────────────────────────────────────────

final secureStorageProvider = Provider<FlutterSecureStorage>((_) {
  if (kIsWeb) {
    return const FlutterSecureStorage(
      webOptions: WebOptions(dbName: 'aiot_ras', publicKey: 'aiot_ras_key'),
    );
  }
  return const FlutterSecureStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return ApiClient(storage: storage);
});

// ── Repository providers ──────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConstants.useMock) return MockAuthRepository();
  return AuthRepositoryImpl(ref.watch(apiClientProvider));
});

final pondRepositoryProvider = Provider<PondRepository>((ref) {
  if (AppConstants.useMock) return MockPondRepository();
  return PondRepositoryImpl(ref.watch(apiClientProvider));
});

final readingRepositoryProvider = Provider<ReadingRepository>((ref) {
  if (AppConstants.useMock) return MockReadingRepository();
  return ReadingRepositoryImpl(ref.watch(apiClientProvider));
});

final alertRepositoryProvider = Provider<AlertRepository>((ref) {
  if (AppConstants.useMock) return MockAlertRepository();
  return AlertRepositoryImpl(ref.watch(apiClientProvider));
});

// ── Auth state ────────────────────────────────────────────────────────────────

enum SessionStatus {
  authenticated,
  unauthenticated,
  expired,
  serverUnreachable,
}

class AuthState {
  const AuthState({this.user, this.token, this.isLoading = false, this.error});
  final UserModel? user;
  final String? token;
  final bool isLoading;
  final String? error;

  bool get isAuthenticated => token != null && token!.isNotEmpty;

  AuthState copyWith({
    UserModel? user,
    String? token,
    bool? isLoading,
    String? error,
    bool clearUser = false,
    bool clearToken = false,
    bool clearError = false,
  }) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        token: clearToken ? null : (token ?? this.token),
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<void> init() async {
    final client = ref.read(apiClientProvider);
    final token = await client.readToken();
    if (token != null && token.isNotEmpty) {
      final storage = ref.read(secureStorageProvider);
      final userJson = await storage.read(key: AppConstants.userKey);
      UserModel? user;
      if (userJson != null) {
        try {
          user = UserModel.fromJson(
            jsonDecode(userJson) as Map<String, dynamic>,
          );
        } catch (_) {}
      }
      state = AuthState(token: token, user: user);
    }
  }

  /// Memeriksa keabsahan sesi ke backend saat layar pembuka (splash).
  /// Sesuai DESIGN.md 6.11: batas waktu maksimal 8 detik.
  Future<SessionStatus> checkSession() async {
    final client = ref.read(apiClientProvider);
    final token = await client.readToken();
    if (token == null || token.isEmpty) {
      state = const AuthState();
      return SessionStatus.unauthenticated;
    }

    try {
      final repo = ref.read(authRepositoryProvider);
      // Validasi token ke endpoint /me; me() kini membiarkan exception naik.
      final user = await repo.me();
      if (user != null) {
        final storage = ref.read(secureStorageProvider);
        await storage.write(
          key: AppConstants.userKey,
          value: jsonEncode(user.toJson()),
        );
        state = AuthState(token: token, user: user);
        return SessionStatus.authenticated;
      }
      // me() mengembalikan null hanya pada mock — anggap tidak terautentikasi.
      state = const AuthState();
      return SessionStatus.unauthenticated;
    } on UnauthorizedException {
      // 401: token tidak valid / kedaluwarsa
      await logout();
      state = AuthState(error: AppStrings.sessionExpiredSplash);
      return SessionStatus.expired;
    } on NetworkException {
      // Tidak dapat terhubung ke server
      state = state.copyWith(error: AppStrings.serverUnreachableSplash);
      return SessionStatus.serverUnreachable;
    } on TimeoutException {
      // Waktu permintaan habis
      state = state.copyWith(error: AppStrings.serverUnreachableSplash);
      return SessionStatus.serverUnreachable;
    } catch (_) {
      // Galat tak terduga lain — anggap server tidak terjangkau
      state = state.copyWith(error: AppStrings.serverUnreachableSplash);
      return SessionStatus.serverUnreachable;
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final result = await repo.login(email, password);
      final storage = ref.read(secureStorageProvider);
      await storage.write(
        key: AppConstants.userKey,
        value: jsonEncode(result.user.toJson()),
      );
      state = AuthState(token: result.token, user: result.user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {}
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

// ── Theme preference ──────────────────────────────────────────────────────────

class ThemeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setTheme(ThemeMode mode) => state = mode;
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(
  ThemeNotifier.new,
);
