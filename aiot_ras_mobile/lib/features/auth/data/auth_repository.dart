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
    final data = await _client.post(
      '/login',
      body: {'email': email, 'password': password},
    ) as Map<String, dynamic>;
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _client.saveToken(token);
    return (token: token, user: user);
  }

  @override
  Future<void> logout() async {
    try {
      await _client.post('/logout', body: {}, requiresAuth: true);
    } finally {
      await _client.clearToken();
    }
  }

  @override
  Future<UserModel?> me() async {
    // Biarkan exception (401, NetworkException, dsb.) naik ke pemanggil
    // agar checkSession() dapat membedakan sesi habis vs. server mati.
    final data = await _client.get('/me') as Map<String, dynamic>;
    return UserModel.fromJson(
      data['data'] != null
          ? data['data'] as Map<String, dynamic>
          : data,
    );
  }
}
