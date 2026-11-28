// ── Reading Repository ────────────────────────────────────────────────────────
library;

import '../../../core/network/api_client.dart';
import '../data/reading_model.dart';
import '../data/threshold_model.dart';

abstract class ReadingRepository {
  Future<LatestReadingResponse> getLatest(int pondId);
  Future<({List<SensorReadingModel> data, int lastPage, int currentPage})> getReadings(
    int pondId, {
    String? from,
    String? to,
    String? parameter,
    int perPage = 15,
    int page = 1,
  });
  Future<SeriesResponse> getSeries(
    int pondId, {
    required String parameter,
    String? from,
    String? to,
    required String bucket,
  });
  Future<List<ThresholdModel>> getThresholds();
}

class ReadingRepositoryImpl implements ReadingRepository {
  const ReadingRepositoryImpl(this._client);
  final ApiClient _client;

  @override
  Future<LatestReadingResponse> getLatest(int pondId) async {
    // GET /api/v1/ponds/{pond}/readings/latest
    final data = await _client.get(
      'ponds/$pondId/readings/latest',
    ) as Map<String, dynamic>;
    return LatestReadingResponse.fromJson(data);
  }

  @override
  Future<({List<SensorReadingModel> data, int lastPage, int currentPage})>
  getReadings(
    int pondId, {
    String? from,
    String? to,
    String? parameter,
    int perPage = 15,
    int page = 1,
  }) async {
    final q = <String, dynamic>{
      'per_page': perPage,
      'page': page,
    };
    if (from != null) q['from'] = from;
    if (to != null) q['to'] = to;
    if (parameter != null) q['parameter'] = parameter;
    // GET /api/v1/ponds/{pond}/readings
    final data = await _client.get(
      'ponds/$pondId/readings',
      queryParameters: q,
    ) as Map<String, dynamic>;
    final list = (data['data'] as List<dynamic>)
        .map((e) => SensorReadingModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = data['meta'] as Map<String, dynamic>? ?? {};
    return (
      data: list,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  Future<SeriesResponse> getSeries(
    int pondId, {
    required String parameter,
    String? from,
    String? to,
    required String bucket,
  }) async {
    final q = <String, dynamic>{
      'parameter': parameter,
      'bucket': bucket,
    };
    if (from != null) q['from'] = from;
    if (to != null) q['to'] = to;
    // GET /api/v1/ponds/{pond}/readings/series
    final data = await _client.get(
      'ponds/$pondId/readings/series',
      queryParameters: q,
    ) as Map<String, dynamic>;
    return SeriesResponse.fromJson(data);
  }

  @override
  Future<List<ThresholdModel>> getThresholds() async {
    // GET /api/v1/thresholds
    final data = await _client.get('thresholds') as Map<String, dynamic>;
    final list = data['data'] as List<dynamic>;
    return list
        .map((e) => ThresholdModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
