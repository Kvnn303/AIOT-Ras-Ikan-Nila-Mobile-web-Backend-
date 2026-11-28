// ── Pond Repository ───────────────────────────────────────────────────────────
library;

import '../../../core/network/api_client.dart';
import '../data/pond_model.dart';

abstract class PondRepository {
  Future<List<PondModel>> listPonds();
}

class PondRepositoryImpl implements PondRepository {
  const PondRepositoryImpl(this._client);
  final ApiClient _client;

  @override
  Future<List<PondModel>> listPonds() async {
    // GET /api/v1/ponds
    final data = await _client.get('ponds') as Map<String, dynamic>;
    final list = data['data'] as List<dynamic>;
    return list
        .map((e) => PondModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
