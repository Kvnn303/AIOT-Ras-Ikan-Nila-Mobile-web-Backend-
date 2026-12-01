import 'package:aiot_ras_mobile/core/utils/search_debouncer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('debouncer publishes only the latest normalized query', () async {
    final values = <String>[];
    final debouncer = SearchDebouncer(
      duration: Duration.zero,
      onValue: values.add,
    );

    debouncer.schedule('  Kolam ');
    debouncer.schedule('  Perangkat ');
    await Future<void>.delayed(Duration.zero);

    expect(values, ['perangkat']);
    debouncer.dispose();
  });
}
