import 'dart:convert';
import 'dart:typed_data';

import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_threshold_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {Headers.contentTypeHeader: ['application/json']},
    );

Map<String, dynamic> _thresholdJson({
  String parameter = 'ph',
  double normalMin = 6,
  double normalMax = 8,
  double dangerMin = 5,
  double dangerMax = 9,
}) => {
  'id': 1,
  'parameter': parameter,
  'label': 'pH',
  'unit': 'pH',
  'decimals': 2,
  'normal_min': normalMin,
  'normal_max': normalMax,
  'danger_min': dangerMin,
  'danger_max': dangerMax,
  'created_at': null,
  'updated_at': null,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('list mengambil collection dan memetakan enam field ambang OpenAPI', () async {
    final parameters = [
      'ph',
      'temperature',
      'ammonia',
      'turbidity',
      'dissolved_oxygen',
      'water_level',
    ];
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({
        'data': parameters.map((parameter) => _thresholdJson(parameter: parameter)).toList(),
      }),
    );
    final repository = AdminThresholdRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final thresholds = await repository.listThresholds();

    expect(thresholds.map((threshold) => threshold.parameter), parameters);
    expect(thresholds.first.normalMin, 6);
    expect(thresholds.first.dangerMax, 9);
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.uri.path, '/api/v1/admin/thresholds');
  });

  test('update mengirim PATCH parameter dan field sesuai kontrak', () async {
    final adapter = _FakeHttpClientAdapter(
      (options) => _jsonResponse({
        'data': _thresholdJson(normalMin: 6.2, normalMax: 8.2),
      }),
    );
    final repository = AdminThresholdRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final updated = await repository.updateThreshold(
      parameter: 'ph',
      normalMin: 6.2,
      normalMax: 8.2,
      dangerMin: 5,
      dangerMax: 9,
    );

    expect(updated.normalMin, 6.2);
    expect(adapter.requests.single.method, 'PATCH');
    expect(adapter.requests.single.uri.path, '/api/v1/admin/thresholds/ph');
    expect(
      jsonDecode(adapter.requests.single.data as String),
      {
        'parameter': 'ph',
        'normal_min': 6.2,
        'normal_max': 8.2,
        'danger_min': 5,
        'danger_max': 9,
      },
    );
  });

  test('create mengirim POST collection dengan body ThresholdWrite', () async {
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({'data': _thresholdJson(parameter: 'ph')}),
    );
    final repository = AdminThresholdRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final created = await repository.createThreshold(
      parameter: 'ph',
      normalMin: 6,
      normalMax: 8,
      dangerMin: 5,
      dangerMax: 9,
    );

    expect(created.parameter, 'ph');
    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.uri.path, '/api/v1/admin/thresholds');
    expect(
      jsonDecode(adapter.requests.single.data as String),
      {
        'parameter': 'ph',
        'normal_min': 6,
        'normal_max': 8,
        'danger_min': 5,
        'danger_max': 9,
      },
    );
  });

  test('update memetakan galat API tanpa mengubah tipe', () async {
    final cases = <int, Type>{
      401: UnauthorizedException,
      403: ForbiddenException,
      404: NotFoundException,
      422: ValidationException,
      429: TooManyRequestsException,
      500: ServerException,
    };

    for (final entry in cases.entries) {
      final adapter = _FakeHttpClientAdapter(
        (_) => _jsonResponse({
          'message': 'Ambang batas tidak dapat disimpan.',
          if (entry.key == 422)
            'errors': {'normal_min': ['Batas minimum tidak valid.']},
          'code': entry.key == 422 ? 'validation_error' : 'server_error',
        }, statusCode: entry.key),
      );
      final repository = AdminThresholdRepositoryImpl(
        ApiClient(httpClientAdapter: adapter),
      );

      await expectLater(
        repository.updateThreshold(
          parameter: 'ph',
          normalMin: 6,
          normalMax: 8,
          dangerMin: 5,
          dangerMax: 9,
        ),
        throwsA(
          isA<AppException>().having(
            (error) => error.runtimeType,
            'runtimeType',
            entry.value,
          ),
        ),
      );
    }
  });
}
