import 'package:aiot_ras_mobile/features/admin/data/admin_summary_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses all admin summary counts and status buckets', () {
    final summary = AdminSummary.fromJson({
      'ponds': {
        'total': 5,
        'active': 4,
        'by_status': {
          'normal': 1,
          'warning': 1,
          'danger': 1,
          'offline': 1,
          'no_data': 1,
        },
      },
      'devices': {'total': 4, 'active': 3, 'offline': 1},
      'alerts': {'active': 2, 'unread': 1},
      'users': {
        'total': 6,
        'active': 5,
        'admin': 2,
        'petugas': 4,
        'google_linked': 3,
      },
      'generated_at': '2026-11-29T11:05:00Z',
    });

    expect(summary.ponds.total, 5);
    expect(summary.ponds.byStatus['no_data'], 1);
    expect(summary.devices.offline, 1);
    expect(summary.alerts.unread, 1);
    expect(summary.users.googleLinked, 3);
    expect(summary.generatedAt, DateTime.utc(2026, 11, 29, 11, 5));
  });

  test('missing or null optional fields safely default to zero', () {
    final summary = AdminSummary.fromJson({
      'ponds': {'total': null, 'by_status': <String, dynamic>{}},
      'devices': null,
      'alerts': <String, dynamic>{},
      'users': {'google_linked': null},
      'generated_at': null,
    });

    expect(summary.ponds.total, 0);
    expect(summary.ponds.byStatus.values, everyElement(0));
    expect(summary.devices.total, 0);
    expect(summary.alerts.active, 0);
    expect(summary.users.googleLinked, 0);
    expect(summary.generatedAt, isNull);
  });
}
