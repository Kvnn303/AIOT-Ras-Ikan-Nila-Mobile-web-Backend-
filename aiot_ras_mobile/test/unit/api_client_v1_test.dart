import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:typed_data';

import 'package:aiot_ras_mobile/core/constants/app_constants.dart';
import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_repository.dart';
import 'package:aiot_ras_mobile/features/auth/data/auth_repository.dart';
import 'package:aiot_ras_mobile/features/pond/data/pond_repository.dart';
import 'package:aiot_ras_mobile/features/readings/data/reading_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(RequestOptions options);

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final _AdapterHandler handler;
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

ResponseBody _jsonResponse(
  Object data, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
      ...?headers,
    },
  );
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Normalisasi API_BASE_URL dan prefiks /api/v1', () {
    test('apiPrefix tunggal /api/v1 dan base URL hasil resolve memakai prefiks itu', () {
      expect(AppConstants.apiPrefix, '/api/v1');
      // Tidak mengunci nilai compile-time API_BASE_URL supaya suite tetap
      // lolos saat dijalankan dengan --dart-define=API_BASE_URL=...
      expect(
        AppConstants.resolvedApiBaseUrl,
        AppConstants.normalizeApiBaseUrl(AppConstants.apiBaseUrl),
      );
      expect(AppConstants.resolvedApiBaseUrl.endsWith('/api/v1'), isTrue);
      expect(AppConstants.resolvedApiBaseUrl.endsWith('/api'), isFalse);
    });

    test('normalizeApiBaseUrl menerima host polos, trailing /, /api, dan /api/v1', () {
      expect(
        AppConstants.normalizeApiBaseUrl('http://127.0.0.1:8000'),
        'http://127.0.0.1:8000/api/v1',
      );
      expect(
        AppConstants.normalizeApiBaseUrl('http://127.0.0.1:8000/'),
        'http://127.0.0.1:8000/api/v1',
      );
      expect(
        AppConstants.normalizeApiBaseUrl('http://127.0.0.1:8000/api'),
        'http://127.0.0.1:8000/api/v1',
      );
      expect(
        AppConstants.normalizeApiBaseUrl('http://127.0.0.1:8000/api/'),
        'http://127.0.0.1:8000/api/v1',
      );
      expect(
        AppConstants.normalizeApiBaseUrl('https://ras.example.com/api/v1/'),
        'https://ras.example.com/api/v1',
      );
    });
  });

  group('Seluruh endpoint repository memakai prefiks /api/v1/', () {
    test('auth, pond, reading, threshold, dan alert mengirim request ke /api/v1/*', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        final path = options.uri.path;
        if (path == '/api/v1/login') {
          return _jsonResponse({
            'token': 'tok-rahasia-uji',
            'user': {
              'id': 2,
              'name': 'Petugas RAS',
              'email': 'petugas@ras.local',
              'role': 'petugas',
              'is_active': true,
            },
          });
        }
        if (path == '/api/v1/me') {
          return _jsonResponse({
            'id': 2,
            'name': 'Petugas RAS',
            'email': 'petugas@ras.local',
            'role': 'petugas',
            'is_active': true,
          });
        }
        if (path == '/api/v1/logout') {
          return _jsonResponse({'message': 'Berhasil logout.'});
        }
        if (path == '/api/v1/ponds' || path == '/api/v1/thresholds') {
          return _jsonResponse({'data': []});
        }
        if (path == '/api/v1/ponds/5/readings/latest') {
          return _jsonResponse({
            'pond_id': 5,
            'pond_name': 'Kolam 5',
            'device_offline': false,
            'parameters': <String, dynamic>{},
          });
        }
        if (path == '/api/v1/ponds/5/readings') {
          return _jsonResponse({
            'data': [],
            'meta': {'last_page': 1, 'current_page': 1},
          });
        }
        if (path == '/api/v1/ponds/5/readings/series') {
          return _jsonResponse({
            'pond_id': 5,
            'parameter': 'ph',
            'bucket': 'hour',
            'data': [],
          });
        }
        if (path == '/api/v1/alerts') {
          return _jsonResponse({
            'data': [],
            'meta': {'last_page': 1, 'current_page': 1, 'total': 0},
          });
        }
        if (path == '/api/v1/alerts/9/read') {
          return _jsonResponse({
            'data': {
              'id': 9,
              'pond_id': 5,
              'parameter': 'ph',
              'level': 'warning',
              'value': 6.0,
              'message': 'pH rendah',
              'is_active': true,
            },
          });
        }
        return _jsonResponse({'message': 'Not found', 'code': 'not_found'}, statusCode: 404);
      });

      // Pakai nilai lama berakhiran /api untuk membuktikan normalisasi tetap bekerja.
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000/api',
        httpClientAdapter: adapter,
      );

      final authRepo = AuthRepositoryImpl(client);
      final pondRepo = PondRepositoryImpl(client);
      final readingRepo = ReadingRepositoryImpl(client);
      final alertRepo = AlertRepositoryImpl(client);

      await authRepo.login('petugas@ras.local', 'password');
      await authRepo.me();
      await pondRepo.listPonds();
      await readingRepo.getLatest(5);
      await readingRepo.getReadings(5);
      await readingRepo.getSeries(5, parameter: 'ph', bucket: 'hour');
      await readingRepo.getThresholds();
      await alertRepo.listAlerts(activeOnly: true);
      await alertRepo.markAsRead(9);
      await authRepo.logout();

      final paths = adapter.requests.map((r) => r.uri.path).toList();
      expect(paths, [
        '/api/v1/login',
        '/api/v1/me',
        '/api/v1/ponds',
        '/api/v1/ponds/5/readings/latest',
        '/api/v1/ponds/5/readings',
        '/api/v1/ponds/5/readings/series',
        '/api/v1/thresholds',
        '/api/v1/alerts',
        '/api/v1/alerts/9/read',
        '/api/v1/logout',
      ]);
      for (final p in paths) {
        expect(p.startsWith('/api/v1/'), isTrue);
      }
    });
  });

  group('ApiClient pemetaan galat seragam {message, errors, code}', () {
    test('401 pada rute terautentikasi memetakan ke "Sesi berakhir, silakan masuk lagi", hapus token, dan trigger redirect SEKALI', () async {
      FlutterSecureStorage.setMockInitialValues({
        AppConstants.tokenKey: 'token-lama-123',
        AppConstants.userKey: '{"id":1}',
      });
      var unauthorizedCalls = 0;

      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Unauthenticated.', 'code': 'unauthenticated'},
          statusCode: 401,
        );
      });

      final client = ApiClient(
        httpClientAdapter: adapter,
        onUnauthorized: () {
          unauthorizedCalls++;
        },
      );

      // Dua request paralel sama-sama mendapat 401 -> callback hanya dipanggil SEKALI.
      await Future.wait([
        expectLater(
          client.get('/ponds'),
          throwsA(
            isA<UnauthorizedException>().having(
              (e) => e.message,
              'message',
              'Sesi berakhir, silakan masuk lagi',
            ),
          ),
        ),
        expectLater(
          client.get('/alerts'),
          throwsA(isA<UnauthorizedException>()),
        ),
      ]);

      expect(unauthorizedCalls, 1);
      expect(await client.readToken(), isNull);
    });

    test('401 pada /login tidak menghapus token dan tidak memicu interceptor sesi', () async {
      FlutterSecureStorage.setMockInitialValues({
        AppConstants.tokenKey: 'token-sebelumnya',
      });
      var unauthorizedCalls = 0;

      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Raw server auth msg', 'code': 'unauthenticated'},
          statusCode: 401,
        );
      });

      final client = ApiClient(
        httpClientAdapter: adapter,
        onUnauthorized: () {
          unauthorizedCalls++;
        },
      );

      await expectLater(
        client.post(
          '/login',
          body: {'email': 'petugas@ras.local', 'password': 'salah'},
          requiresAuth: false,
        ),
        throwsA(
          isA<UnauthorizedException>().having(
            (e) => e.message,
            'message',
            'Email atau kata sandi salah.',
          ),
        ),
      );

      expect(unauthorizedCalls, 0);
      expect(await client.readToken(), 'token-sebelumnya');
    });

    test('403 memetakan ke "Anda tidak punya akses"', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Forbidden raw trace', 'code': 'forbidden'},
          statusCode: 403,
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/ponds'),
        throwsA(
          isA<ForbiddenException>().having(
            (e) => e.message,
            'message',
            'Anda tidak punya akses',
          ),
        ),
      );
    });

    test('404 memetakan ke NotFoundException', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'No query results for model', 'code': 'not_found'},
          statusCode: 404,
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/ponds/999'),
        throwsA(
          isA<NotFoundException>().having(
            (e) => e.message,
            'message',
            'Data tidak ditemukan',
          ),
        ),
      );
    });

    test('422 memetakan errors per kolom', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {
            'message': 'Data yang dikirim tidak valid.',
            'errors': {
              'email': ['Format email tidak valid.'],
              'password': ['Kata sandi wajib diisi.'],
            },
            'code': 'validation_error',
          },
          statusCode: 422,
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.post('/login', body: {'email': 'x', 'password': ''}),
        throwsA(
          isA<ValidationException>()
              .having((e) => e.errors?['email'], 'email', ['Format email tidak valid.'])
              .having((e) => e.errors?['password'], 'password', ['Kata sandi wajib diisi.']),
        ),
      );
    });

    test('429 memetakan ke "Terlalu banyak percobaan, coba lagi sebentar" dan membaca Retry-After', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Too Many Attempts.', 'code': 'throttled'},
          statusCode: 429,
          headers: {'retry-after': ['45']},
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/alerts'),
        throwsA(
          isA<TooManyRequestsException>()
              .having(
                (e) => e.message,
                'message',
                'Terlalu banyak percobaan, coba lagi sebentar',
              )
              .having((e) => e.retryAfter, 'retryAfter', const Duration(seconds: 45)),
        ),
      );
    });

    test('429 membatasi Retry-After angka maksimal 240 detik', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Too Many Attempts.', 'code': 'throttled'},
          statusCode: 429,
          headers: {'retry-after': ['600']},
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/alerts'),
        throwsA(
          isA<TooManyRequestsException>().having(
            (e) => e.retryAfter,
            'retryAfter',
            const Duration(seconds: 240),
          ),
        ),
      );
    });

    test('429 membatasi Retry-After HTTP-date maksimal 240 detik', () async {
      final target = DateTime.now().toUtc().add(const Duration(minutes: 10));
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Too Many Attempts.', 'code': 'throttled'},
          statusCode: 429,
          headers: {
            'retry-after': [HttpDate.format(target)],
          },
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/alerts'),
        throwsA(
          isA<TooManyRequestsException>().having(
            (e) => e.retryAfter,
            'retryAfter',
            const Duration(seconds: 240),
          ),
        ),
      );
    });

    test('500 memetakan ke "Server bermasalah, coba lagi" tanpa membocorkan teks mentah server', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {
            'message': 'SQLSTATE[HY000] stack trace internal',
            'code': 'server_error',
          },
          statusCode: 500,
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/ponds'),
        throwsA(
          isA<ServerException>()
              .having((e) => e.message, 'message', 'Server bermasalah, coba lagi')
              .having((e) => e.message, 'no SQLSTATE', isNot(contains('SQLSTATE'))),
        ),
      );
    });

    test('timeout & connectionError memetakan ke "Tidak dapat terhubung ke server"', () async {
      final timeoutAdapter = _FakeHttpClientAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      });
      final networkAdapter = _FakeHttpClientAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });

      final c1 = ApiClient(httpClientAdapter: timeoutAdapter);
      final c2 = ApiClient(httpClientAdapter: networkAdapter);

      await expectLater(
        c1.get('/ponds'),
        throwsA(
          isA<TimeoutException>().having(
            (e) => e.message,
            'message',
            'Tidak dapat terhubung ke server',
          ),
        ),
      );
      await expectLater(
        c2.get('/ponds'),
        throwsA(
          isA<NetworkException>().having(
            (e) => e.message,
            'message',
            'Tidak dapat terhubung ke server',
          ),
        ),
      );
    });

    test('token tidak muncul pada log saat request atau galat', () async {
      const secretToken = 'secret-bearer-token-xyz987';
      FlutterSecureStorage.setMockInitialValues({
        AppConstants.tokenKey: secretToken,
      });
      final logs = <String>[];

      await runZoned(
        () async {
          final adapter = _FakeHttpClientAdapter((options) async {
            return _jsonResponse(
              {'message': 'Error with $secretToken', 'code': 'server_error'},
              statusCode: 500,
            );
          });
          final client = ApiClient(httpClientAdapter: adapter);
          try {
            await client.get('/ponds');
          } on AppException catch (e) {
            expect(e.toString(), isNot(contains(secretToken)));
          }
        },
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            logs.add(line);
          },
        ),
      );

      expect(logs.join('\n'), isNot(contains(secretToken)));
    });

    test('menolak path absolut agar token tidak terkirim ke host lain', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({'data': []});
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('https://jahat.example.com/api/v1/ponds'),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        client.get('//jahat.example.com/ponds'),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        client.post('http://jahat.example.com/login', body: const {}),
        throwsA(isA<ArgumentError>()),
      );
      expect(adapter.requests, isEmpty);
    });

    test('500 dengan body non-JSON (HTML proxy) tetap dipetakan ke ServerException', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          '<html><body>502 Bad Gateway</body></html>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/ponds'),
        throwsA(
          isA<ServerException>()
              .having((e) => e.message, 'message', 'Server bermasalah, coba lagi')
              .having(
                (e) => e.message,
                'tanpa teks HTML',
                isNot(contains('Bad Gateway')),
              ),
        ),
      );
    });

    test('respons galat non-JSON selain 5xx menampilkan pesan server generik', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          '<html><body>Bad Request internal detail</body></html>',
          400,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/ponds'),
        throwsA(
          isA<ServerException>()
              .having((e) => e.message, 'message', 'Server bermasalah, coba lagi')
              .having(
                (e) => e.message,
                'tanpa detail mentah',
                isNot(contains('Bad Request')),
              ),
        ),
      );
    });

    test('429 dengan Retry-After format HTTP-date dihitung sebagai durasi', () async {
      final target = DateTime.now().toUtc().add(const Duration(seconds: 90));
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Too Many Attempts.', 'code': 'throttled'},
          statusCode: 429,
          headers: {
            'retry-after': [HttpDate.format(target)],
          },
        );
      });
      final client = ApiClient(httpClientAdapter: adapter);

      await expectLater(
        client.get('/alerts'),
        throwsA(
          isA<TooManyRequestsException>()
              .having((e) => e.retryAfter, 'retryAfter', isNotNull)
              .having(
                (e) => e.retryAfter!.inSeconds,
                'detik',
                inInclusiveRange(85, 90),
              ),
        ),
      );
    });

    test('penjaga 401 aktif kembali setelah saveToken (sesi baru tetap diarahkan)', () async {
      var unauthorizedCalls = 0;
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {'message': 'Unauthenticated.', 'code': 'unauthenticated'},
          statusCode: 401,
        );
      });
      final client = ApiClient(
        httpClientAdapter: adapter,
        onUnauthorized: () {
          unauthorizedCalls++;
        },
      );

      await client.saveToken('token-sesi-1');
      await expectLater(
        client.get('/ponds'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(unauthorizedCalls, 1);
      expect(await client.readToken(), isNull);

      await client.saveToken('token-sesi-2');
      await expectLater(
        client.get('/ponds'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(unauthorizedCalls, 2);
      expect(await client.readToken(), isNull);
    });
  });
}
