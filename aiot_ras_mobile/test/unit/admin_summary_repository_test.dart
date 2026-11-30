import 'dart:convert';
import 'dart:typed_data';

import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_summary_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {Headers.contentTypeHeader: ['application/json']},
    );

Map<String, dynamic> _summaryJson() => {
  'data': {
    'ponds': {
      'total': 1,
      'active': 1,
      'by_status': {
        'normal': 0,
        'warning': 0,
        'danger': 0,
        'offline': 0,
        'no_data': 1,
      },
    },
    'devices': {'total': 1, 'active': 0, 'offline': 1},
    'alerts': {'active': 0, 'unread': 0},
    'users': {
      'total': 1,
      'active': 1,
      'admin': 1,
      'petugas': 0,
      'google_linked': 0,
    },
    'generated_at': '2026-11-29T11:05:00Z',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('GET summary memakai route admin dan membaca envelope data', () async {
    final adapter = _FakeHttpClientAdapter((_) => _json(_summaryJson()));
    final repository = AdminSummaryRepositoryImpl(
      ApiClient(httpClientAdapter: adapter),
    );

    final summary = await repository.getSummary();

    expect(adapter.request?.method, 'GET');
    expect(adapter.request?.uri.path, '/api/v1/admin/summary');
    expect(summary.ponds.byStatus['no_data'], 1);
    expect(summary.devices.offline, 1);
  });

  test('summary mempertahankan galat 401 dan 403 serta galat jaringan', () async {
    for (final status in [401, 403]) {
      final repository = AdminSummaryRepositoryImpl(
        ApiClient(
          httpClientAdapter: _FakeHttpClientAdapter(
            (_) => _json({'message': 'Ditolak.', 'code': 'forbidden'}, status: status),
          ),
        ),
      );
      await expectLater(
        repository.getSummary(),
        throwsA(isA<AppException>()),
      );
    }

    final networkRepository = AdminSummaryRepositoryImpl(
      ApiClient(
        httpClientAdapter: _FakeHttpClientAdapter((options) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          );
        }),
      ),
    );
    await expectLater(
      networkRepository.getSummary(),
      throwsA(isA<NetworkException>()),
    );
  });
}
