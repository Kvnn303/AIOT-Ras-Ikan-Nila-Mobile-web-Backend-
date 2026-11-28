import '../../../core/network/api_client.dart';
import '../../pond/data/pond_model.dart';

abstract class AdminPondRepository {
  Future<List<PondModel>> listPonds();

  Future<PondModel> createPond({
    required String name,
    required String location,
    required bool isActive,
  });

  Future<PondModel> updatePond({
    required int id,
    required String name,
    required String location,
    required bool isActive,
  });

  Future<void> deletePond(int id);
}

class AdminPondRepositoryImpl implements AdminPondRepository {
  const AdminPondRepositoryImpl(this._client);

  final ApiClient _client;

  @override
  Future<List<PondModel>> listPonds() async {
    final response = await _client.get('admin/ponds') as Map<String, dynamic>;
    final data = response['data'] as List<dynamic>? ?? const [];
    return data
        .map((item) => PondModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<PondModel> createPond({
    required String name,
    required String location,
    required bool isActive,
  }) async {
    final response = await _client.post(
      'admin/ponds',
      body: _writePayload(name: name, location: location, isActive: isActive),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return PondModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<PondModel> updatePond({
    required int id,
    required String name,
    required String location,
    required bool isActive,
  }) async {
    final response = await _client.patch(
      'admin/ponds/$id',
      body: _writePayload(name: name, location: location, isActive: isActive),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return PondModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<void> deletePond(int id) async {
    await _client.delete('admin/ponds/$id', requiresAuth: true);
  }

  Map<String, dynamic> _writePayload({
    required String name,
    required String location,
    required bool isActive,
  }) => {
    'name': name.trim(),
    'location': location.trim(),
    'is_active': isActive,
  };
}
