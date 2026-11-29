import 'dart:convert';
import 'dart:typed_data';

import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_device_repository.dart';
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

Map<String, dynamic> _deviceJson(
  int id, {
  String name = 'Sensor Uji',
  bool active = true,
}) => {
  'id': id,
  'pond_id': 4,
  'name': name,
  'is_active': active,
  'is_online': true,
  'last_seen_at': '2026-11-28T00:00:00Z',
  'created_at': '2026-11-01T00:00:00Z',
  'updated_at': '2026-11-28T00:00:00Z',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('list mengambil seluruh halaman paginasi perangkat', () async {
    final adapter = _FakeHttpClientAdapter((options) {
      final page = int.parse(options.uri.queryParameters['page'] ?? '1');
      final deviceId = page == 1 ? 1 : 2;
      return _jsonResponse({
        'data': [_deviceJson(deviceId)],
        'meta': {'current_page': page, 'last_page': 2},
        'links': {'next': page == 1 ? '/api/v1/admin/devices?page=2' : null},
      });
    });
    final repository = AdminDeviceRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final devices = await repository.listDevices();

    expect(devices.map((device) => device.id), [1, 2]);
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.map((request) => request.method), ['GET', 'GET']);
    expect(
      adapter.requests.map((request) => request.uri.path),
      ['/api/v1/admin/devices', '/api/v1/admin/devices'],
    );
    expect(
      adapter.requests.map((request) => request.uri.queryParameters['page']),
      ['1', '2'],
    );
    expect(
      adapter.requests.first.uri.queryParameters['per_page'],
      '100',
    );
  });

  test('create, update, toggle, delete, dan rotate memakai route v1 yang tepat',
      () async {
    final adapter = _FakeHttpClientAdapter((options) {
      switch (options.method) {
        case 'POST' when options.uri.path.endsWith('/rotate-key'):
          return _jsonResponse({
            'message': 'Kunci perangkat berhasil diputar ulang.',
            'device_id': 8,
            'plain_api_key': 'fixture-key-only',
          });
        case 'POST':
          return _jsonResponse({
            'data': {
              ..._deviceJson(8, name: 'Sensor Baru'),
              'plain_api_key': 'fixture-key-only',
            },
          }, statusCode: 201);
        case 'PATCH':
          return _jsonResponse({
            'data': _deviceJson(
              8,
              name: 'Sensor Ubah',
              active: jsonDecode(options.data as String)['is_active'] as bool,
            ),
          });
        case 'DELETE':
          return _jsonResponse({'message': 'Perangkat dihapus.'});
        default:
          return _jsonResponse({'message': 'Metode tidak didukung.'}, statusCode: 500);
      }
    });
    final repository = AdminDeviceRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final created = await repository.createDevice(
      pondId: 4,
      name: 'Sensor Baru',
      isActive: true,
    );
    final updated = await repository.updateDevice(
      id: 8,
      pondId: 4,
      name: 'Sensor Ubah',
      isActive: true,
    );
    final disabled = await repository.setActive(updated, false);
    await repository.deleteDevice(8);
    final rotatedKey = await repository.rotateKey(8);

    expect(created.device.id, 8);
    expect(created.plainApiKey, 'fixture-key-only');
    expect(updated.name, 'Sensor Ubah');
    expect(disabled.isActive, isFalse);
    expect(rotatedKey, 'fixture-key-only');
    expect(
      adapter.requests.map((request) => request.method),
      ['POST', 'PATCH', 'PATCH', 'DELETE', 'POST'],
    );
    expect(
      adapter.requests.map((request) => request.uri.path),
      [
        '/api/v1/admin/devices',
        '/api/v1/admin/devices/8',
        '/api/v1/admin/devices/8',
        '/api/v1/admin/devices/8',
        '/api/v1/admin/devices/8/rotate-key',
      ],
    );
    final createBody =
        jsonDecode(adapter.requests[0].data as String) as Map<String, dynamic>;
    expect(createBody, {'pond_id': 4, 'name': 'Sensor Baru', 'is_active': true});
    final toggleBody =
        jsonDecode(adapter.requests[2].data as String) as Map<String, dynamic>;
    expect(toggleBody, {'pond_id': 4, 'name': 'Sensor Ubah', 'is_active': false});
    expect(jsonDecode(adapter.requests[4].data as String), isEmpty);
  });

  test('pemetaan galat admin perangkat mempertahankan tipe galat API', () async {
    final cases = <int, Type>{
      401: UnauthorizedException,
      403: ForbiddenException,
      404: NotFoundException,
      409: ConflictException,
      422: ValidationException,
      429: TooManyRequestsException,
      500: ServerException,
    };

    for (final entry in cases.entries) {
      final adapter = _FakeHttpClientAdapter((_) => _jsonResponse({
        'message': 'Perangkat tidak dapat dihapus.',
        if (entry.key == 422) 'errors': {'name': ['Nama perangkat tidak valid.']},
        'code': entry.key == 422 ? 'validation_error' : 'server_error',
      }, statusCode: entry.key));
      final repository = AdminDeviceRepositoryImpl(
        ApiClient(httpClientAdapter: adapter),
      );

      await expectLater(
        repository.deleteDevice(8),
        throwsA(isA<AppException>().having(
          (error) => error.runtimeType,
          'runtimeType',
          entry.value,
        )),
      );
      if (entry.key == 409) {
        expect(
          await _capturedConflict(repository),
          'Perangkat tidak dapat dihapus.',
        );
      }
      if (entry.key == 422) {
        expect(
          await _capturedValidationMessage(repository),
          'Perangkat tidak dapat dihapus.',
        );
      }
    }
  });
}

Future<String> _capturedConflict(AdminDeviceRepository repository) async {
  try {
    await repository.deleteDevice(8);
  } on ConflictException catch (error) {
    return error.message;
  }
  throw StateError('ConflictException tidak diterima.');
}

Future<String?> _capturedValidationMessage(
  AdminDeviceRepository repository,
) async {
  try {
    await repository.deleteDevice(8);
  } on ValidationException catch (error) {
    return error.serverMessage;
  }
  throw StateError('ValidationException tidak diterima.');
}
