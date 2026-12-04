import 'dart:async';
import 'dart:ui' as ui;

import 'package:app/core/design/app_theme.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/onboarding/splash_screen.dart';
import 'package:app/features/virtual_lab/widgets/canvas_frame.dart';
import 'package:app/shared/widgets/app_route.dart';
import 'package:app/shared/widgets/async_content.dart';
import 'package:app/shared/widgets/skeleton.dart';
import 'package:app/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';

Widget _host(Widget child, {bool reducedMotion = false}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Builder(
      builder: (BuildContext context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: Scaffold(body: child),
      ),
    ),
  );
}

class _ThrowingPainter extends CustomPainter {
  _ThrowingPainter({required this.fail});

  bool fail;
  int calls = 0;

  @override
  void paint(Canvas canvas, Size size) {
    calls++;
    canvas.save();
    canvas.translate(10, 10);
    if (fail) throw StateError('kanvas rusak');
    canvas.drawRect(Offset.zero & const Size(4, 4), Paint());
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThrowingPainter oldDelegate) => true;
}

void main() {
  setUpAll(loadAppFonts);

  group('AsyncContent', () {
    testWidgets('menampilkan skeleton lalu konten', (WidgetTester tester) async {
      final Completer<int> completer = Completer<int>();
      await tester.pumpWidget(
        _host(
          AsyncContent<int>(
            load: () => completer.future,
            skeleton: const Text('memuat'),
            builder: (BuildContext context, int value) => Text('nilai $value'),
          ),
        ),
      );
      expect(find.text('memuat'), findsOneWidget);
      completer.complete(3);
      await tester.pump();
      expect(find.text('nilai 3'), findsOneWidget);
      expect(find.text('memuat'), findsNothing);
    });

    testWidgets('galat menampilkan ErrorState, detail, dan Coba Lagi memanggil ulang', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      await tester.pumpWidget(
        _host(
          AsyncContent<int>(
            load: () async {
              calls++;
              if (calls == 1) throw StateError('rusak');
              return 7;
            },
            errorTitle: 'Data tidak dapat dimuat',
            skeleton: const Text('memuat'),
            builder: (BuildContext context, int value) => Text('nilai $value'),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Data tidak dapat dimuat'), findsOneWidget);
      expect(find.text(AppStrings.genericError), findsOneWidget);
      expect(find.textContaining('rusak'), findsNothing);

      await tester.tap(find.text(AppStrings.showDetail));
      await tester.pump();
      expect(find.textContaining('StateError'), findsOneWidget);
      expect(find.text(AppStrings.hideDetail), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      await tester.pump();
      await tester.pump();
      expect(calls, 2);
      expect(find.text('nilai 7'), findsOneWidget);
    });

    testWidgets('batas waktu 5 detik berubah menjadi galat yang dapat dicoba lagi', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      final Completer<int> second = Completer<int>();
      await tester.pumpWidget(
        _host(
          AsyncContent<int>(
            load: () {
              calls++;
              return calls == 1 ? Completer<int>().future : second.future;
            },
            skeleton: const Text('memuat'),
            builder: (BuildContext context, int value) => Text('nilai $value'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 4900));
      expect(find.text('memuat'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('memuat'), findsNothing);
      expect(find.text(AppStrings.retry), findsOneWidget);
      await tester.tap(find.text(AppStrings.showDetail));
      await tester.pump();
      expect(find.textContaining('Waktu tunggu habis setelah 5 detik'), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      await tester.pump();
      expect(find.text('memuat'), findsOneWidget);
      second.complete(9);
      await tester.pump();
      expect(find.text('nilai 9'), findsOneWidget);
    });

    testWidgets('hasil percobaan lama diabaikan setelah Coba Lagi', (WidgetTester tester) async {
      final List<Completer<int>> loads = <Completer<int>>[];
      await tester.pumpWidget(
        _host(
          AsyncContent<int>(
            load: () {
              final Completer<int> c = Completer<int>();
              loads.add(c);
              return c.future;
            },
            timeout: const Duration(seconds: 1),
            skeleton: const Text('memuat'),
            builder: (BuildContext context, int value) => Text('nilai $value'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.tap(find.text(AppStrings.retry));
      await tester.pump();
      loads.first.complete(1);
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text('nilai 1'), findsNothing);
      expect(find.text('memuat'), findsOneWidget);
      loads.last.complete(2);
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text('nilai 1'), findsNothing);
      expect(find.text('nilai 2'), findsOneWidget);
    });
  });

  group('state views', () {
    testWidgets('EmptyState menampilkan judul, pesan, dan aksi opsional', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _host(
          EmptyState(
            title: 'Materi belum tersedia',
            message: 'Tambahkan berkas lalu jalankan skrip persiapan.',
            actionLabel: 'Muat ulang',
            onAction: () => taps++,
          ),
        ),
      );
      expect(find.text('Materi belum tersedia'), findsOneWidget);
      expect(find.text('Tambahkan berkas lalu jalankan skrip persiapan.'), findsOneWidget);
      await tester.tap(find.text('Muat ulang'));
      expect(taps, 1);
      expect(
        find.bySemanticsLabel(
          'Materi belum tersedia. Tambahkan berkas lalu jalankan skrip persiapan.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('ErrorState tanpa onRetry tidak menampilkan tombol', (WidgetTester tester) async {
      await tester.pumpWidget(_host(const ErrorState(title: 'Gagal')));
      expect(find.text('Gagal'), findsOneWidget);
      expect(find.text(AppStrings.retry), findsNothing);
      expect(find.text(AppStrings.showDetail), findsNothing);
    });

    testWidgets('ErrorState muat pada ponsel kecil dengan teks 200%', (WidgetTester tester) async {
      tester.view.physicalSize = const ui.Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        _host(
          ErrorState(
            title: 'Bank soal tidak dapat dimuat',
            detail: 'FormatException: ${'x' * 400}',
            onRetry: () {},
          ),
        ),
      );
      await tester.tap(find.text(AppStrings.showDetail));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('reduced motion', () {
    testWidgets('Shimmer beranimasi normal dan diam saat reduced motion', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host(const Shimmer(child: SizedBox(width: 100, height: 20))));
      expect(find.byType(ShaderMask), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(
        _host(const Shimmer(child: SizedBox(width: 100, height: 20)), reducedMotion: true),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(ShaderMask), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(_host(const Shimmer(child: SizedBox(width: 100, height: 20))));
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(ShaderMask), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);
    });

    for (final bool reduced in <bool>[false, true]) {
      testWidgets(
        'transisi halaman ${reduced ? 'langsung saat' : 'fade-through tanpa'} reduced motion',
        (WidgetTester tester) async {
          final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
          await tester.pumpWidget(
            MaterialApp(
              navigatorKey: navigator,
              theme: AppTheme.light(),
              builder: (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
                child: child!,
              ),
              home: const Scaffold(body: Text('awal')),
            ),
          );
          unawaited(
            navigator.currentState!.push(
              appRoute<void>((_) => const Scaffold(body: Text('tujuan'))),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
          final Finder target = find.text('tujuan');
          expect(target, findsOneWidget);
          final Finder fades = find.ancestor(of: target, matching: find.byType(FadeTransition));
          if (reduced) {
            expect(fades, findsNothing);
          } else {
            expect(fades, findsWidgets);
            expect(tester.widget<FadeTransition>(fades.first).opacity.value, lessThan(1.0));
          }
          await tester.pumpAndSettle();
        },
      );
    }

    testWidgets('splash dengan reduced motion tetap masuk ke layar sambutan', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpApp(tester, skipSplash: false);
      expect(find.byType(SplashGate), findsOneWidget);
      final AnimatedSwitcher switcher = tester.widget<AnimatedSwitcher>(
        find.descendant(of: find.byType(SplashGate), matching: find.byType(AnimatedSwitcher)).first,
      );
      expect(switcher.duration, Duration.zero);
      await tester.pump(const Duration(milliseconds: 800));
      await settleFrames(tester);
      expect(find.text('Selamat Datang di VisWa!'), findsOneWidget);
    });
  });

  group('GuardedCanvas', () {
    testWidgets(
      'painter yang gagal diganti panel galat tanpa merusak aplikasi, lalu dapat dimuat ulang',
      (WidgetTester tester) async {
        final _ThrowingPainter painter = _ThrowingPainter(fail: true);
        await tester.pumpWidget(
          _host(SizedBox(width: 300, height: 240, child: GuardedCanvas(painter: painter))),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(CanvasErrorPanel), findsOneWidget);
        expect(find.text('Kanvas tidak dapat digambar'), findsOneWidget);
        expect(find.textContaining('kanvas rusak'), findsOneWidget);

        painter.fail = false;
        await tester.tap(find.text('Muat ulang mode'));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(CanvasErrorPanel), findsNothing);
        expect(painter.calls, greaterThanOrEqualTo(2));
      },
    );
  });
}
