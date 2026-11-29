import 'dart:convert';
import 'dart:typed_data';

import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_user_repository.dart';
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

Map<String, dynamic> _userJson(
  int id, {
  String name = 'Pengguna Uji',
  String email = 'uji@ras.local',
  String role = 'petugas',
  bool active = true,
}) => {
  'id': id,
  'name': name,
  'email': email,
  'role': role,
  'is_active': active,
  'email_verified_at': null,
  'created_at': '2026-11-01T00:00:00Z',
  'updated_at': '2026-11-28T00:00:00Z',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('list mengambil seluruh halaman pengguna', () async {
    final adapter = _FakeHttpClientAdapter((options) {
      final page = int.parse(options.uri.queryParameters['page'] ?? '1');
      return _jsonResponse({
        'data': [_userJson(page, name: 'Pengguna $page')],
        'meta': {'current_page': page, 'last_page': 2},
        'links': {'next': page == 1 ? '/api/v1/users?page=2' : null},
      });
    });
    final repository = AdminUserRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final users = await repository.listUsers();

    expect(users.map((user) => user.id), [1, 2]);
    expect(adapter.requests.map((request) => request.method), ['GET', 'GET']);
    expect(
      adapter.requests.map((request) => request.uri.path),
      ['/api/v1/users', '/api/v1/users'],
    );
    expect(
      adapter.requests.map((request) => request.uri.queryParameters['page']),
      ['1', '2'],
    );
    expect(adapter.requests.first.uri.queryParameters['per_page'], '100');
  });

  test('create, update, toggle, dan delete memakai kontrak pengguna', () async {
    final adapter = _FakeHttpClientAdapter((options) {
      switch (options.method) {
        case 'POST':
          final body = jsonDecode(options.data as String) as Map<String, dynamic>;
          return _jsonResponse({
            'data': _userJson(
              3,
              name: body['name'] as String,
              email: body['email'] as String,
              role: body['role'] as String,
              active: body['is_active'] as bool,
            ),
          }, statusCode: 201);
        case 'PATCH':
          final body = jsonDecode(options.data as String) as Map<String, dynamic>;
          return _jsonResponse({
            'data': _userJson(
              3,
              name: body['name'] as String,
              email: body['email'] as String,
              role: body['role'] as String,
              active: body['is_active'] as bool,
            ),
          });
        case 'DELETE':
          return _jsonResponse({'message': 'Pengguna dihapus.'});
        default:
          return _jsonResponse({'message': 'Metode tidak didukung.'}, statusCode: 500);
      }
    });
    final repository = AdminUserRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final created = await repository.createUser(
      name: 'Pengguna Baru',
      email: 'baru@ras.local',
      password: 'Sandi-Uji-932',
      role: 'petugas',
      isActive: true,
    );
    final updated = await repository.updateUser(
      id: 3,
      name: 'Pengguna Ubah',
      email: 'ubah@ras.local',
      role: 'admin',
      isActive: true,
    );
    final disabled = await repository.setActive(updated, false);
    await repository.deleteUser(3);

    expect(created.role, 'petugas');
    expect(updated.role, 'admin');
    expect(disabled.isActive, isFalse);
    expect(
      adapter.requests.map((request) => request.method),
      ['POST', 'PATCH', 'PATCH', 'DELETE'],
    );
    expect(
      adapter.requests.map((request) => request.uri.path),
      [
        '/api/v1/users',
        '/api/v1/users/3',
        '/api/v1/users/3',
        '/api/v1/users/3',
      ],
    );
    expect(
      jsonDecode(adapter.requests[0].data as String),
      {
        'name': 'Pengguna Baru',
        'email': 'baru@ras.local',
        'password': 'Sandi-Uji-932',
        'role': 'petugas',
        'is_active': true,
      },
    );
    expect(
      jsonDecode(adapter.requests[1].data as String),
      {
        'name': 'Pengguna Ubah',
        'email': 'ubah@ras.local',
        'role': 'admin',
        'is_active': true,
      },
    );
    expect(
      jsonDecode(adapter.requests[2].data as String),
      {
        'name': 'Pengguna Ubah',
        'email': 'ubah@ras.local',
        'role': 'admin',
        'is_active': false,
      },
    );
  });

  test('pemetaan galat pengguna mempertahankan tipe dan pesan API', () async {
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
        'message': 'Operasi pengguna ditolak.',
        if (entry.key == 422) 'errors': {'email': ['Email tidak valid.']},
        'code': entry.key == 422 ? 'validation_error' : 'forbidden',
      }, statusCode: entry.key));
      final repository = AdminUserRepositoryImpl(
        ApiClient(httpClientAdapter: adapter),
      );

      final expectedMessage = switch (entry.key) {
        403 => 'Anda tidak punya akses',
        409 => 'Operasi pengguna ditolak.',
        _ => null,
      };
      await expectLater(
        repository.deleteUser(7),
        throwsA(
          isA<AppException>()
              .having(
                (error) => error.runtimeType,
                'runtimeType',
                entry.value,
              )
              .having(
                (error) => error.message,
                'message',
                expectedMessage == null
                    ? isA<String>()
                    : equals(expectedMessage),
              ),
        ),
      );
    }
  });
}
