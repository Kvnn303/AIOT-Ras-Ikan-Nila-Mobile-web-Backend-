import '../../../core/network/api_client.dart';
import 'admin_summary_model.dart';

abstract class AdminSummaryRepository {
  Future<AdminSummary> getSummary();
}

class AdminSummaryRepositoryImpl implements AdminSummaryRepository {
  const AdminSummaryRepositoryImpl(this._client);

  final ApiClient _client;

  @override
  Future<AdminSummary> getSummary() async {
    final response = await _client.get('admin/summary', requiresAuth: true)
        as Map<String, dynamic>;
    return AdminSummary.fromJson(response['data'] as Map<String, dynamic>);
  }
}

/// Nilai nol merupakan keadaan kosong yang sah untuk mode demo lokal.
class MockAdminSummaryRepository implements AdminSummaryRepository {
  @override
  Future<AdminSummary> getSummary() async => AdminSummary.fromJson({
    'ponds': {
      'total': 0,
      'active': 0,
      'by_status': {
        'normal': 0,
        'warning': 0,
        'danger': 0,
        'offline': 0,
        'no_data': 0,
      },
    },
    'devices': {'total': 0, 'active': 0, 'offline': 0},
    'alerts': {'active': 0, 'unread': 0},
    'users': {
      'total': 0,
      'active': 0,
      'admin': 0,
      'petugas': 0,
      'google_linked': 0,
    },
  });
}
