// ── Repositories ─────────────────────────────────────────────────────────────
library;

import '../../../core/network/api_client.dart';
import '../../auth/data/user_model.dart';

abstract class AuthRepository {
  Future<({String token, UserModel user})> login(String email, String password);
  Future<void> logout();
  Future<UserModel?> me();
}

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._client);
  final ApiClient _client;

  @override
  Future<({String token, UserModel user})> login(
    String email,
    String password,
  ) async {
    // POST /api/v1/login
    final data = await _client.post(
      'login',
      body: {'email': email, 'password': password},
    ) as Map<String, dynamic>;
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _client.saveToken(token);
    return (token: token, user: user);
  }

  @override
  Future<void> logout() async {
    // POST /api/v1/logout
    try {
      await _client.post('logout', body: {}, requiresAuth: true);
    } finally {
      await _client.clearToken();
    }
  }

  @override
  Future<UserModel?> me() async {
    // GET /api/v1/me — biarkan exception naik agar checkSession() membedakan 401 vs jaringan.
    final data = await _client.get('me') as Map<String, dynamic>;
    return UserModel.fromJson(
      data['data'] != null
          ? data['data'] as Map<String, dynamic>
          : data,
    );
  }
}
