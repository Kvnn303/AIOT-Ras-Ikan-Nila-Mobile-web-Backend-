import '../../../core/network/api_client.dart';
import 'admin_user_model.dart';

abstract class AdminUserRepository {
  Future<List<AdminUser>> listUsers();

  Future<AdminUser> createUser({
    required String name,
    required String email,
    required String password,
    required String role,
    required bool isActive,
  });

  Future<AdminUser> updateUser({
    required int id,
    required String name,
    required String email,
    String? password,
    required String role,
    required bool isActive,
  });

  Future<AdminUser> setActive(AdminUser user, bool isActive);

  Future<void> deleteUser(int id);
}

class AdminUserRepositoryImpl implements AdminUserRepository {
  const AdminUserRepositoryImpl(this._client);

  final ApiClient _client;

  @override
  Future<List<AdminUser>> listUsers() async {
    final users = <AdminUser>[];
    var page = 1;
    var lastPage = 1;

    while (page <= lastPage) {
      final response = await _client.get(
        'users',
        queryParameters: {'page': page, 'per_page': 100},
        requiresAuth: true,
      ) as Map<String, dynamic>;
      final data = response['data'] as List<dynamic>? ?? const [];
      users.addAll(
        data.map((item) => AdminUser.fromJson(item as Map<String, dynamic>)),
      );

      final meta = response['meta'];
      if (meta is Map && meta['last_page'] is num) {
        lastPage = (meta['last_page'] as num).toInt();
      } else {
        lastPage = page;
      }
      page++;
    }

    return users;
  }

  @override
  Future<AdminUser> createUser({
    required String name,
    required String email,
    required String password,
    required String role,
    required bool isActive,
  }) async {
    final response = await _client.post(
      'users',
      body: _writePayload(
        name: name,
        email: email,
        password: password,
        role: role,
        isActive: isActive,
      ),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return AdminUser.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<AdminUser> updateUser({
    required int id,
    required String name,
    required String email,
    String? password,
    required String role,
    required bool isActive,
  }) async {
    final response = await _client.patch(
      'users/$id',
      body: _writePayload(
        name: name,
        email: email,
        password: password,
        role: role,
        isActive: isActive,
      ),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return AdminUser.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<AdminUser> setActive(AdminUser user, bool isActive) => updateUser(
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role,
    isActive: isActive,
  );

  @override
  Future<void> deleteUser(int id) async {
    await _client.delete('users/$id', requiresAuth: true);
  }

  Map<String, dynamic> _writePayload({
    required String name,
    required String email,
    String? password,
    required String role,
    required bool isActive,
  }) => {
    'name': name.trim(),
    'email': email.trim(),
    if (password != null && password.isNotEmpty) 'password': password,
    'role': role,
    'is_active': isActive,
  };
}
