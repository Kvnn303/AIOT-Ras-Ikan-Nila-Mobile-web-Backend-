import 'package:aiot_ras_mobile/features/admin/data/admin_user_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _baseUser({
  Object? googleLinked = false,
  Object? lastLoginAt,
  Object? lastLoginMethod,
  bool includeLoginFields = true,
}) => {
  'id': 4,
  'name': 'Pengguna Uji',
  'email': 'uji@ras.local',
  'role': 'petugas',
  'is_active': true,
  if (includeLoginFields) ...{
    'google_linked': googleLinked,
    'last_login_at': lastLoginAt,
    'last_login_method': lastLoginMethod,
  },
};

void main() {
  test('parses Google and last-login metadata without exposing google_id', () {
    final user = AdminUser.fromJson(_baseUser(
      googleLinked: true,
      lastLoginAt: '2026-11-29T11:05:00+00:00',
      lastLoginMethod: 'google',
    ));

    expect(user.googleLinked, isTrue);
    expect(user.lastLoginAt, DateTime.utc(2026, 11, 29, 11, 5));
    expect(user.lastLoginMethod, 'google');
    expect(user.toJson(), isNot(contains('google_id')));
  });

  test('absent, null, and malformed login metadata parse defensively', () {
    final absent = AdminUser.fromJson(_baseUser(includeLoginFields: false));
    final nullable = AdminUser.fromJson(_baseUser(
      googleLinked: null,
      lastLoginAt: null,
      lastLoginMethod: null,
    ));
    final malformed = AdminUser.fromJson(_baseUser(
      googleLinked: 'yes',
      lastLoginAt: 'bukan-waktu',
      lastLoginMethod: 'unknown',
    ));

    for (final user in [absent, nullable, malformed]) {
      expect(user.googleLinked, isFalse);
      expect(user.lastLoginAt, isNull);
      expect(user.lastLoginMethod, isNull);
    }
  });
}
