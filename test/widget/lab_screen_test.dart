import 'dart:ui' as ui;

import 'package:app/core/strings.dart';
import 'package:app/features/virtual_lab/domain/experiment_mode.dart';
import 'package:app/features/virtual_lab/domain/lab_params.dart';
import 'package:app/features/virtual_lab/engine/audio_engine.dart';
import 'package:app/features/virtual_lab/widgets/lab_screen.dart';
import 'package:app/features/virtual_lab/widgets/help_panel.dart';
import 'package:app/features/virtual_lab/widgets/mode_help.dart';
import 'package:app/features/virtual_lab/widgets/mode_selector.dart';
import 'package:app/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_audio_engine.dart';
import '../helpers/fonts.dart';
import '../helpers/lab_harness.dart';

Finder _chip(ExperimentMode mode) =>
    find.descendant(of: find.byType(ModeSelector), matching: find.text(mode.label));

Future<void> _selectMode(WidgetTester tester, ExperimentMode mode) async {
  await tester.ensureVisible(_chip(mode));
  await tester.pump();
  await tester.tap(_chip(mode));
  await tester.pump();
}

Finder _labCanvas() =>
    find.byWidgetPredicate((Widget w) => w is CustomPaint && w.size == Size.infinite).first;

void main() {
  setUpAll(loadAppFonts);

  group('masuk Lab', () {
    testWidgets('skeleton singkat tampil dulu lalu berganti dengan konten', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester, settle: false);
      expect(find.byType(LabSkeleton), findsOneWidget);
      expect(find.byType(LabBody), findsNothing);
      await tester.pump();
      expect(find.byType(LabSkeleton), findsNothing);
      expect(find.byType(LabBody), findsOneWidget);
      await disposeLab(tester, lab);
    });

    testWidgets('mulai di Intro, dijeda, dengan tombol Mulai menonjol dan suara mati', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      expect(lab.controller.mode, ExperimentMode.intro);
      expect(lab.controller.isRunning, isFalse);
      expect(find.text(AppStrings.play), findsOneWidget);
      expect(find.text(AppStrings.audioOff), findsOneWidget);
      expect(find.text('Dijeda'), findsOneWidget);
      expect(find.text('Animasi diperlambat ×1000'), findsOneWidget);
      await disposeLab(tester, lab);
    });

    testWidgets('kelima chip mode tersedia dan terpilih ditandai secara semantik', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final LabHandle lab = await pumpLab(tester);
      for (final ExperimentMode mode in ExperimentMode.values) {
        expect(_chip(mode), findsOneWidget, reason: mode.label);
      }
      expect(find.bySemanticsLabel('Mode Intro, terpilih'), findsOneWidget);
      expect(find.bySemanticsLabel('Mode Measure'), findsOneWidget);
      handle.dispose();
      await disposeLab(tester, lab);
    });
  });

  group('tanpa overflow di semua ukuran, skala teks, dan mode', () {
    const List<(String, ui.Size)> sizes = <(String, ui.Size)>[
      ('ponsel kecil 320×568', ui.Size(320, 568)),
      ('ponsel standar 360×800', ui.Size(360, 800)),
      ('ponsel besar 412×915', ui.Size(412, 915)),
      ('lanskap ponsel 800×360', ui.Size(800, 360)),
      ('tablet potret 800×1280', ui.Size(800, 1280)),
      ('tablet lebar 1280×800', ui.Size(1280, 800)),
    ];

    for (final (String, ui.Size) entry in sizes) {
      for (final double scale in <double>[1.0, 2.0]) {
        testWidgets('${entry.$1}, teks ${(scale * 100).round()}%', (WidgetTester tester) async {
          final LabHandle lab = await pumpLab(tester, size: entry.$2, textScale: scale);
          for (final ExperimentMode mode in ExperimentMode.values) {
            lab.controller.selectMode(mode);
            lab.controller.play();
            await tester.pump(const Duration(milliseconds: 50));
            await tester.pump(const Duration(milliseconds: 50));
            expect(tester.takeException(), isNull, reason: '${entry.$1} ${mode.label} teks $scale');
            lab.controller.pause();
          }
          await disposeLab(tester, lab);
        });
      }
    }
  });

  group('pemutaran', () {
    testWidgets('Mulai menjalankan dan berganti menjadi Jeda, lalu kembali', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      await tester.tap(find.text(AppStrings.play));
      await tester.pump();
      expect(lab.controller.isRunning, isTrue);
      expect(find.text(AppStrings.pause), findsOneWidget);
      expect(find.text('Berjalan'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 200));
      expect(lab.controller.clock.physicalSeconds, greaterThan(0));

      await tester.tap(find.text(AppStrings.pause));
      await tester.pump();
      expect(lab.controller.isRunning, isFalse);
      expect(find.text(AppStrings.play), findsOneWidget);
      await disposeLab(tester, lab);
    });

    testWidgets('Reset mengembalikan parameter bawaan dan menjeda', (WidgetTester tester) async {
      final LabHandle lab = await pumpLab(tester);
      lab.controller.setIntroFrequency(900);
      lab.controller.play();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text(AppStrings.reset));
      await tester.pump();
      expect(lab.controller.intro.frequency, 440);
      expect(lab.controller.isRunning, isFalse);
      expect(lab.controller.clock.physicalSeconds, 0);
      await disposeLab(tester, lab);
    });

    testWidgets('Langkah maju seperempat periode hanya saat dijeda', (WidgetTester tester) async {
      final LabHandle lab = await pumpLab(tester);
      await tester.tap(find.byTooltip('Langkah seperempat periode (T/4) saat dijeda'));
      await tester.pump();
      expect(lab.controller.clock.physicalSeconds, closeTo(1 / 440 / 4, 1e-12));

      lab.controller.play();
      await tester.pump();
      final IconButton step = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.skip_next_rounded),
      );
      expect(step.onPressed, isNull);
      await disposeLab(tester, lab);
    });

    testWidgets('pilihan kecepatan mengubah lencana perlambatan', (WidgetTester tester) async {
      final LabHandle lab = await pumpLab(tester);
      await tester.tap(find.text('0,5×'));
      await tester.pump();
      expect(lab.controller.clock.speedMultiplier, 0.5);
      expect(find.text('Animasi diperlambat ×2000'), findsOneWidget);
      await tester.tap(find.text('0,25×'));
      await tester.pump();
      expect(find.text('Animasi diperlambat ×4000'), findsOneWidget);
      await disposeLab(tester, lab);
    });

    testWidgets('pintasan keyboard: Spasi memulai dan R mereset saat fokus di area lab', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      Focus.of(
        tester.element(
          find.descendant(of: find.byType(LabBody), matching: find.byType(LayoutBuilder)).first,
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(lab.controller.isRunning, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.pump();
      expect(lab.controller.isRunning, isFalse);
      await disposeLab(tester, lab);
    });
  });

  group('parameter', () {
    testWidgets('tombol + menambah satu langkah dan memengaruhi model', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      await tester.tap(find.byTooltip('Tambah Frekuensi'));
      await tester.pump();
      expect(lab.controller.intro.frequency, 450);
      expect(find.text('450'), findsWidgets);
      expect(find.textContaining('0,762'), findsWidgets);
      await tester.tap(find.byTooltip('Kurangi Amplitudo'));
      await tester.pump();
      expect(lab.controller.intro.amplitude, 49);
      await disposeLab(tester, lab);
    });

    testWidgets('menyeret slider mengubah frekuensi sesuai langkah 10 Hz', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      final Finder slider = find.byType(Slider).first;
      await tester.drag(slider, const Offset(100, 0));
      await tester.pump();
      expect(lab.controller.intro.frequency, greaterThan(440));
      expect(lab.controller.intro.frequency % 10, 0);
      await disposeLab(tester, lab);
    });

    testWidgets('melewati batas menampilkan banner info dan menjepit nilai', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      lab.controller.setIntroFrequency(2000);
      await tester.pump();
      await tester.tap(find.byTooltip('Tambah Frekuensi'));
      await tester.pump();
      expect(lab.controller.intro.frequency, 2000);
      expect(find.text(AppStrings.clampNotice), findsOneWidget);

      await tester.tap(find.byTooltip('Tutup info'));
      await tester.pump();
      expect(find.text(AppStrings.clampNotice), findsNothing);
      await disposeLab(tester, lab);
    });

    testWidgets('slider mengumumkan nama, nilai, dan satuan', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final LabHandle lab = await pumpLab(tester);
      final SemanticsNode node = tester.getSemantics(find.byType(Slider).first);
      expect(
        node,
        isSemantics(
          label: 'Frekuensi',
          value: '440 hertz',
          isSlider: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      handle.dispose();
      await disposeLab(tester, lab);
    });

    testWidgets('semua tombol ikon memenuhi target sentuh 48 dp', (WidgetTester tester) async {
      final LabHandle lab = await pumpLab(tester);
      for (final Element element in find.byType(IconButton).evaluate()) {
        final Size size = tester.getSize(find.byElementPredicate((Element e) => e == element));
        expect(size.width, greaterThanOrEqualTo(47.9));
        expect(size.height, greaterThanOrEqualTo(47.9));
      }
      await disposeLab(tester, lab);
    });
  });

  group('ganti mode', () {
    testWidgets('mengetuk chip mengganti mode tanpa memulai ulang aplikasi dan menjeda simulasi', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      lab.controller.play();
      await tester.pump(const Duration(milliseconds: 100));
      await _selectMode(tester, ExperimentMode.twoSources);
      await tester.pump(const Duration(milliseconds: 300));
      expect(lab.controller.mode, ExperimentMode.twoSources);
      expect(lab.controller.isRunning, isFalse);
      expect(lab.controller.clock.physicalSeconds, 0);
      expect(find.text('Jarak sumber (d)'), findsWidgets);
      expect(find.bySemanticsLabel('Mode Two Sources, terpilih'), findsOneWidget);
      await disposeLab(tester, lab);
    });

    testWidgets('parameter tiap mode bertahan saat berpindah mode dan kembali', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      lab.controller.setIntroFrequency(700);
      await _selectMode(tester, ExperimentMode.airPressure);
      await _selectMode(tester, ExperimentMode.intro);
      expect(lab.controller.intro.frequency, 700);
      await disposeLab(tester, lab);
    });

    testWidgets('ringkasan kanvas berubah mengikuti mode dan parameter, bukan per frame', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final LabHandle lab = await pumpLab(tester);
      expect(
        find.bySemanticsLabel(RegExp('frekuensi 440 hertz, panjang gelombang 0,780 meter')),
        findsOneWidget,
      );
      lab.controller.setIntroFrequency(880);
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp('frekuensi 880 hertz, panjang gelombang 0,390 meter')),
        findsOneWidget,
      );
      handle.dispose();
      await disposeLab(tester, lab);
    });
  });

  group('audio', () {
    testWidgets('mengetuk Suara mati menyalakan suara dengan status jelas', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      await tester.tap(find.text(AppStrings.audioOff));
      await tester.pump();
      await tester.pump();
      expect(find.text(AppStrings.audioOn), findsOneWidget);
      expect(lab.audio.lastTones.single.frequency, 440);
      await tester.tap(find.text(AppStrings.audioOn));
      await tester.pump();
      await tester.pump();
      expect(find.text(AppStrings.audioOff), findsOneWidget);
      await disposeLab(tester, lab);
    });

    testWidgets(
      'perangkat tanpa dukungan: tombol dinonaktifkan dengan penjelasan, visual tetap jalan',
      (WidgetTester tester) async {
        final FakeAudioEngine engine = FakeAudioEngine(
          availability: const AudioAvailability.unsupported('tak ada'),
        );
        final LabHandle lab = await pumpLab(tester, audio: engine);
        await tester.tap(find.text(AppStrings.audioOff));
        await tester.pump();
        await tester.pump();
        expect(find.text('Suara tidak tersedia'), findsOneWidget);
        expect(find.textContaining(AppStrings.audioUnsupported), findsOneWidget);
        await tester.tap(find.text(AppStrings.play));
        await tester.pump();
        expect(lab.controller.isRunning, isTrue);
        await disposeLab(tester, lab);
      },
    );

    testWidgets('mode Reflection tidak memakai suara dan tombol dinonaktifkan', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      await _selectMode(tester, ExperimentMode.reflection);
      expect(find.text('Tanpa suara'), findsOneWidget);
      await disposeLab(tester, lab);
    });
  });

  group('bantuan', () {
    testWidgets('ikon ⓘ membuka bottom sheet berisi batasan model dan Esc menutupnya', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      await tester.tap(find.byTooltip('Bantuan mode Intro'));
      await tester.pumpAndSettle();
      expect(find.text('Bantuan: Intro'), findsOneWidget);
      expect(find.text('Batasan model'), findsOneWidget);
      expect(find.textContaining('bukan gerak melintang partikel udara'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(HelpPanel), matching: find.text('T = 1 / f')),
        findsOneWidget,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Bantuan: Intro'), findsNothing);
      await disposeLab(tester, lab);
    });

    testWidgets('setiap mode memiliki teks Batasan model', (WidgetTester tester) async {
      for (final ExperimentMode mode in ExperimentMode.values) {
        final HelpContent help = ModeHelp.of(mode);
        expect(help.limitation, isNotEmpty, reason: mode.label);
        expect(help.steps, isNotEmpty);
        expect(help.equations, isNotEmpty);
      }
      expect(ModeHelp.intro.limitation, contains('Amplitudo di sini adalah ukuran relatif'));
      expect(ModeHelp.measure.limitation, contains('ketidakpastian alat'));
      expect(ModeHelp.twoSources.limitation, contains('tanpa pantulan ruangan'));
      expect(ModeHelp.reflection.limitation, contains('Difraksi'));
      expect(ModeHelp.airPressure.limitation, contains('bukan simulasi termodinamika gas lengkap'));
    });
  });

  group('interaksi kanvas', () {
    testWidgets(
      'Measure: mengetuk kanvas menempatkan penanda jarak lalu kedua, mengetuk grafik menempatkan penanda waktu',
      (WidgetTester tester) async {
        final LabHandle lab = await pumpLab(tester);
        await _selectMode(tester, ExperimentMode.measure);
        await tester.pump();

        final Rect canvas = tester.getRect(_labCanvas());
        await tester.tapAt(
          Offset(canvas.left + canvas.width * 0.30, canvas.top + canvas.height * 0.30),
        );
        await tester.pump();
        expect(lab.controller.measure.rulerA, isNotNull);
        await tester.tapAt(
          Offset(canvas.left + canvas.width * 0.55, canvas.top + canvas.height * 0.30),
        );
        await tester.pump();
        expect(lab.controller.measure.rulerB, isNotNull);
        expect(lab.controller.measure.rulerB! > lab.controller.measure.rulerA!, isTrue);

        await tester.tapAt(
          Offset(canvas.left + canvas.width * 0.40, canvas.top + canvas.height * 0.85),
        );
        await tester.pump();
        expect(lab.controller.measure.timeA, isNotNull);
        await tester.scrollUntilVisible(
          find.textContaining('Panjang gelombang teramati'),
          200,
          scrollable: find
              .byWidgetPredicate(
                (Widget w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        expect(find.textContaining('Panjang gelombang teramati'), findsOneWidget);
        await disposeLab(tester, lab);
      },
    );

    testWidgets('Two Sources: menyeret kanvas memindahkan pendengar', (WidgetTester tester) async {
      final LabHandle lab = await pumpLab(tester);
      await _selectMode(tester, ExperimentMode.twoSources);
      await tester.pump();
      final TwoSourcesParams before = lab.controller.twoSources;
      final Rect rect = tester.getRect(_labCanvas());
      await tester.dragFrom(
        Offset(rect.center.dx, rect.top + rect.height * 0.2),
        Offset(rect.width * 0.25, rect.height * 0.35),
      );
      await tester.pump();
      expect(lab.controller.twoSources.listener, isNot(before.listener));
      await disposeLab(tester, lab);
    });

    testWidgets('Reflection: Kirim Pulsa nonaktif saat Kontinu dan aktif saat Pulsa', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      await _selectMode(tester, ExperimentMode.reflection);
      await tester.pump();

      FilledButton fire() =>
          tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Kirim Pulsa'));
      expect(fire().onPressed, isNull);

      await tester.tap(find.text('Pulsa'));
      await tester.pump();
      expect(fire().onPressed, isNotNull);
      await tester.tap(find.text('Kirim Pulsa'));
      await tester.pump();
      expect(lab.controller.pulses.length, 1);
      expect(lab.controller.isRunning, isTrue);
      await disposeLab(tester, lab);
    });

    testWidgets('Air Pressure: menyeret probe mengubah posisi dan pembacaan tekanan', (
      WidgetTester tester,
    ) async {
      final LabHandle lab = await pumpLab(tester);
      await _selectMode(tester, ExperimentMode.airPressure);
      await tester.pump();
      final Rect rect = tester.getRect(_labCanvas());
      await tester.tapAt(Offset(rect.left + rect.width * 0.8, rect.top + rect.height * 0.3));
      await tester.pump();
      expect(lab.controller.pressure.probeX, greaterThan(2.5));
      expect(find.text('Tekanan relatif di probe'), findsOneWidget);
      await disposeLab(tester, lab);
    });
  });
}
