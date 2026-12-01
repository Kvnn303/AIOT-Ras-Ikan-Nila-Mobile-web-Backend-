import 'package:aiot_ras_mobile/core/constants/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('durasi dan jeda gerak mengikuti skala yang ditetapkan', () {
    expect(AppMotion.fast, const Duration(milliseconds: 150));
    expect(AppMotion.base, const Duration(milliseconds: 250));
    expect(AppMotion.slow, const Duration(milliseconds: 400));
    expect(AppMotion.staggerDelay, const Duration(milliseconds: 40));
    expect(AppMotion.summaryCountUp, lessThanOrEqualTo(const Duration(milliseconds: 400)));
  });

  testWidgets('reduceMotion mengembalikan durasi nol', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) => Text(
              '${AppMotion.reduceMotion(context)}:${AppMotion.duration(context, AppMotion.base).inMilliseconds}',
              key: const Key('motion-duration-result'),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.widget<Text>(find.byKey(const Key('motion-duration-result'))).data,
      'true:0',
    );
  });
}
