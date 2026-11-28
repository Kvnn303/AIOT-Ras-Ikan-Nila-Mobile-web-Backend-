// ── Alert Repository ─────────────────────────────────────────────────────────
library;

import '../../../core/network/api_client.dart';
import '../data/alert_model.dart';

abstract class AlertRepository {
  Future<({List<AlertModel> data, int lastPage, int currentPage, int total})>
  listAlerts({
    int? pondId,
    bool? activeOnly,
    int perPage = 15,
    int page = 1,
  });
  Future<AlertModel> markAsRead(int alertId);
}

class AlertRepositoryImpl implements AlertRepository {
  const AlertRepositoryImpl(this._client);
  final ApiClient _client;

  @override
  Future<({List<AlertModel> data, int lastPage, int currentPage, int total})>
  listAlerts({
    int? pondId,
    bool? activeOnly,
    int perPage = 15,
    int page = 1,
  }) async {
    final q = <String, dynamic>{
      'per_page': perPage,
      'page': page,
    };
    if (pondId != null) q['pond_id'] = pondId;
    if (activeOnly != null) q['active'] = activeOnly ? 1 : 0;
    // GET /api/v1/alerts
    final data = await _client.get(
      'alerts',
      queryParameters: q,
    ) as Map<String, dynamic>;
    final list = (data['data'] as List<dynamic>)
        .map((e) => AlertModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = data['meta'] as Map<String, dynamic>? ?? {};
    final total = (meta['total'] as num?)?.toInt() ?? list.length;
    // Try meta first, fall back to links pagination
    final lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
    final currentPage = (meta['current_page'] as num?)?.toInt() ?? 1;
    return (data: list, lastPage: lastPage, currentPage: currentPage, total: total);
  }

  @override
  Future<AlertModel> markAsRead(int alertId) async {
    // PATCH /api/v1/alerts/{alert}/read
    final data = await _client.patch('alerts/$alertId/read') as Map<String, dynamic>;
    return AlertModel.fromJson(data['data'] as Map<String, dynamic>);
  }
}
