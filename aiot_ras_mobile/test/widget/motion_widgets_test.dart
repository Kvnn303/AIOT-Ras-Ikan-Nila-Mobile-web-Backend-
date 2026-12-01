import 'package:aiot_ras_mobile/core/constants/app_motion.dart';
import 'package:aiot_ras_mobile/core/widgets/app_animated_size.dart';
import 'package:aiot_ras_mobile/core/widgets/animated_status_chip.dart';
import 'package:aiot_ras_mobile/core/widgets/count_up_text.dart';
import 'package:aiot_ras_mobile/core/widgets/live_pulse_dot.dart';
import 'package:aiot_ras_mobile/core/widgets/loading_button.dart';
import 'package:aiot_ras_mobile/core/widgets/pressable_scale.dart';
import 'package:aiot_ras_mobile/core/widgets/staggered_entrance.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app(Widget child, {bool reduceMotion = true}) => MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('StaggeredEntrance langsung menampilkan anak saat reduce motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const StaggeredEntrance(
          index: 3,
          child: Text('Konten akhir', key: Key('staggered-child')),
        ),
      ),
    );

    expect(find.byKey(const Key('staggered-child')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('StaggeredEntrance selesai setelah delay dan durasi finite', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const StaggeredEntrance(
          key: ValueKey<String>('stagger-finite'),
          index: 2,
          child: Text('Selesai', key: Key('staggered-complete-child')),
        ),
        reduceMotion: false,
      ),
    );
    await tester.pump(AppMotion.staggerDelay * 2);
    await tester.pump(AppMotion.slow);

    expect(find.byKey(const Key('staggered-complete-child')), findsOneWidget);
    final entrance = find.byKey(const ValueKey<String>('stagger-finite'));
    final scopedTransform = find.descendant(
      of: entrance,
      matching: find.byType(Transform),
    ).first;
    final fade = find.descendant(
      of: entrance,
      matching: find.byType(FadeTransition),
    ).first;
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(
      tester
          .widget<Transform>(scopedTransform)
          .transform
          .getTranslation()
          .y,
      0,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('Reduce Motion menghentikan entrance yang sudah berjalan', (
    tester,
  ) async {
    Widget buildApp({required bool reduceMotion}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: const Scaffold(
          body: StaggeredEntrance(
            key: ValueKey<String>('stagger-reduce-mid-flight'),
            index: 0,
            child: Text('Tetap tampil', key: Key('staggered-mid-flight-child')),
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildApp(reduceMotion: false));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(buildApp(reduceMotion: true));
    await tester.pump();

    final entrance = find.byKey(
      const ValueKey<String>('stagger-reduce-mid-flight'),
    );
    final fade = find.descendant(
      of: entrance,
      matching: find.byType(FadeTransition),
    ).first;
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(find.byKey(const Key('staggered-mid-flight-child')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('AppAnimatedSize aman saat konten tampil dan hilang di dua mode motion', (
    tester,
  ) async {
    for (final reduceMotion in [true, false]) {
      var visible = false;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: Column(
                  children: [
                    TextButton(
                      key: const Key('toggle-sized-content'),
                      onPressed: () => setState(() => visible = !visible),
                      child: const Text('Ubah'),
                    ),
                    AppAnimatedSize(
                      duration: AppMotion.fast,
                      child: visible
                          ? const SizedBox(
                              key: Key('sized-content'),
                              height: 48,
                              child: Text('Pesan galat'),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('toggle-sized-content')));
      await tester.pump();
      await tester.pump(AppMotion.fast);
      expect(find.byKey(const Key('sized-content')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('toggle-sized-content')));
      await tester.pump();
      await tester.pump(AppMotion.fast);
      expect(find.byKey(const Key('sized-content')), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('CountUpText memakai koma dan nilai akhir tepat', (tester) async {
    await tester.pumpWidget(
      app(const CountUpText(
        key: Key('count-up-component'),
        value: 7.25,
        decimals: 2,
        unit: 'mg/L',
      )),
    );

    final component = find.byKey(const Key('count-up-component'));
    final text = tester.widget<Text>(
      find.descendant(of: component, matching: find.byType(Text)),
    );
    expect(text.data, '7,25 mg/L');
    expect(
      tester
          .widget<Semantics>(
            find.descendant(of: component, matching: find.byType(Semantics)).first,
          )
          .properties
          .label,
      '7,25 mg/L',
    );
  });

  testWidgets('LoadingButton mencegah klik kedua ketika proses berlangsung', (
    tester,
  ) async {
    var calls = 0;
    var loading = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: LoadingButton(
              key: const Key('loading-button-test'),
              label: 'Masuk',
              loading: loading,
              onPressed: () => setState(() {
                calls++;
                loading = true;
              }),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('loading-button-test')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('loading-button-test')));

    expect(calls, 1);
    final innerButton = find.descendant(
      of: find.byKey(const Key('loading-button-test')),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(innerButton).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('LivePulseDot statis bila dimatikan atau reduce motion aktif', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const LivePulseDot(key: Key('live-dot-disabled'), enabled: false)),
    );
    expect(find.byKey(const Key('live-dot-disabled')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('PressableScale menyediakan target 48 px dan mengecil saat ditekan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      app(
        const PressableScale(
          key: Key('pressable-scale-test'),
          onPressed: _noop,
          child: Icon(Icons.tune),
        ),
        reduceMotion: false,
      ),
    );

    final rect = tester.getRect(find.byKey(const Key('pressable-scale-test')));
    expect(rect.width, greaterThanOrEqualTo(48));
    expect(rect.height, greaterThanOrEqualTo(48));
    final gesture = await tester.startGesture(rect.center);
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.97);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AnimatedStatusChip mengganti ikon dan kata status', (tester) async {
    await tester.pumpWidget(
      app(const AnimatedStatusChip(key: Key('animated-chip-test'), level: 'normal')),
    );
    expect(find.text('Normal'), findsOneWidget);

    await tester.pumpWidget(
      app(const AnimatedStatusChip(key: Key('animated-chip-test'), level: 'danger')),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Bahaya'), findsOneWidget);
    expect(find.byIcon(Icons.dangerous_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
