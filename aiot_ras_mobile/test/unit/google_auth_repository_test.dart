import 'dart:convert';
import 'dart:typed_data';

import 'package:aiot_ras_mobile/core/constants/app_strings.dart';
import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/features/auth/data/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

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

ResponseBody _response(
  Object body, {
  required int status,
  Map<String, List<String>> headers = const {},
}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        ...headers,
      },
    );

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'loginWithGoogle mengirim ID token ke endpoint v1 dan menyimpan token Sanctum',
    () async {
      final adapter = _FakeHttpClientAdapter((_) async => _response({
            'token': 'sanctum-test-token',
            'user': {
              'id': 3,
              'name': 'Pengguna Uji',
              'email': 'user@example.test',
              'role': 'petugas',
              'is_active': true,
            },
          }, status: 200));
      final client = ApiClient(
        baseUrl: 'http://localhost:8000',
        httpClientAdapter: adapter,
      );

      final result = await AuthRepositoryImpl(client).loginWithGoogle(
        'id-token-fixture',
      );

      expect(adapter.requests.single.uri.path, '/api/v1/auth/google');
      expect(jsonDecode(adapter.requests.single.data as String), {
        'id_token': 'id-token-fixture',
      });
      expect(result.token, 'sanctum-test-token');
      expect(result.user.email, 'user@example.test');
      expect(await client.readToken(), 'sanctum-test-token');
    },
  );

  test('401 Google dipetakan ke pesan penolakan generik', () async {
    final adapter = _FakeHttpClientAdapter((_) async => _response({
          'message': 'Akun Google ini tidak diizinkan masuk.',
          'code': 'unauthenticated',
        }, status: 401));
    final repository = AuthRepositoryImpl(
      ApiClient(baseUrl: 'http://localhost:8000', httpClientAdapter: adapter),
    );

    await expectLater(
      repository.loginWithGoogle('id-token-fixture'),
      throwsA(
        isA<UnauthorizedException>().having(
          (error) => error.message,
          'message',
          AppStrings.googleAccountNotAllowed,
        ),
      ),
    );
  });

  test('429 mempertahankan exception batas percobaan yang sudah ada', () async {
    final adapter = _FakeHttpClientAdapter((_) async => _response({
          'message': 'Terlalu banyak permintaan.',
          'code': 'throttled',
        }, status: 429, headers: {
          'retry-after': ['30'],
        }));
    final repository = AuthRepositoryImpl(
      ApiClient(baseUrl: 'http://localhost:8000', httpClientAdapter: adapter),
    );

    await expectLater(
      repository.loginWithGoogle('id-token-fixture'),
      throwsA(
        isA<TooManyRequestsException>().having(
          (error) => error.message,
          'message',
          AppStrings.rateLimit,
        ),
      ),
    );
  });
}
