import '../../../core/network/api_client.dart';
import 'admin_threshold_model.dart';

abstract class AdminThresholdRepository {
  Future<List<AdminThreshold>> listThresholds();

  Future<AdminThreshold> createThreshold({
    required String parameter,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
  });

  Future<AdminThreshold> updateThreshold({
    required String parameter,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
  });
}

class AdminThresholdRepositoryImpl implements AdminThresholdRepository {
  const AdminThresholdRepositoryImpl(this._client);

  final ApiClient _client;

  @override
  Future<AdminThreshold> createThreshold({
    required String parameter,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
  }) async {
    final response = await _client.post(
      'admin/thresholds',
      body: _writePayload(
        parameter: parameter,
        normalMin: normalMin,
        normalMax: normalMax,
        dangerMin: dangerMin,
        dangerMax: dangerMax,
      ),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return AdminThreshold.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<List<AdminThreshold>> listThresholds() async {
    final response = await _client.get(
      'admin/thresholds',
      requiresAuth: true,
    ) as Map<String, dynamic>;
    final data = response['data'] as List<dynamic>? ?? const [];
    return data
        .map(
          (item) => AdminThreshold.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<AdminThreshold> updateThreshold({
    required String parameter,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
  }) async {
    final response = await _client.patch(
      'admin/thresholds/$parameter',
      body: _writePayload(
        parameter: parameter,
        normalMin: normalMin,
        normalMax: normalMax,
        dangerMin: dangerMin,
        dangerMax: dangerMax,
      ),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return AdminThreshold.fromJson(response['data'] as Map<String, dynamic>);
  }

  Map<String, dynamic> _writePayload({
    required String parameter,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
  }) => {
    'parameter': parameter,
    'normal_min': normalMin,
    'normal_max': normalMax,
    'danger_min': dangerMin,
    'danger_max': dangerMax,
  };
}
