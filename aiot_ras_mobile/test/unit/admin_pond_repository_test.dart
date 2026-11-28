import 'dart:convert';
import 'dart:typed_data';

import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_pond_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = switch (options.method) {
      'GET' => {'data': [_pondJson(7)], 'meta': {}, 'links': {}},
      'POST' => {'data': _pondJson(8, name: 'Kolam Baru')},
      'PATCH' => {'data': _pondJson(7, name: 'Kolam Ubah')},
      'DELETE' => {'message': 'Kolam berhasil dihapus.'},
      _ => <String, dynamic>{'message': 'Metode tidak didukung.'},
    };
    final status = options.method == 'POST' ? 201 : 200;
    return ResponseBody.fromString(
      jsonEncode(response),
      status,
      headers: {Headers.contentTypeHeader: ['application/json']},
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _pondJson(int id, {String name = 'Kolam Uji'}) => {
  'id': id,
  'name': name,
  'location': 'Area timur',
  'is_active': true,
  'active_alerts_count': 0,
  'device_offline': false,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('admin pond repository memakai GET, POST, PATCH, DELETE pada /api/v1', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final adapter = _FakeHttpClientAdapter();
    final client = ApiClient(httpClientAdapter: adapter);
    final repository = AdminPondRepositoryImpl(client);

    final ponds = await repository.listPonds();
    final created = await repository.createPond(
      name: 'Kolam Baru',
      location: 'Area timur',
      isActive: true,
    );
    final updated = await repository.updatePond(
      id: 7,
      name: 'Kolam Ubah',
      location: 'Area barat',
      isActive: false,
    );
    await repository.deletePond(7);

    expect(ponds.single.id, 7);
    expect(created.id, 8);
    expect(updated.name, 'Kolam Ubah');
    expect(
      adapter.requests.map((request) => request.method).toList(),
      ['GET', 'POST', 'PATCH', 'DELETE'],
    );
    expect(
      adapter.requests.map((request) => request.uri.path).toList(),
      [
        '/api/v1/admin/ponds',
        '/api/v1/admin/ponds',
        '/api/v1/admin/ponds/7',
        '/api/v1/admin/ponds/7',
      ],
    );
    for (final request in adapter.requests.skip(1).take(2)) {
      final body = jsonDecode(request.data as String) as Map<String, dynamic>;
      expect(body.keys, containsAll(['name', 'location', 'is_active']));
      expect(body, isNot(contains('control_mode')));
    }
  });
}
