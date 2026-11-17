import 'dart:ui' as ui;

import 'package:app/features/virtual_lab/domain/experiment_mode.dart';
import 'package:app/features/virtual_lab/domain/lab_params.dart';
import 'package:app/features/virtual_lab/engine/simulation_clock.dart';
import 'package:app/features/virtual_lab/rendering/paint_utils.dart';
import 'package:app/features/virtual_lab/rendering/pressure_painter.dart';
import 'package:app/features/virtual_lab/rendering/reflection_painter.dart';
import 'package:app/features/virtual_lab/rendering/world_view.dart';
import 'package:app/features/virtual_lab/widgets/canvas_frame.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/virtual_lab/widgets/mode_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fonts.dart';
import '../helpers/lab_harness.dart';
import '../helpers/render_helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  group('PressureLayout adaptif', () {
    test('grafik tekanan tetap terbaca pada tinggi kanvas umum', () {
      for (final double width in <double>[288, 380, 700]) {
        for (final double height in <double>[260, 277, 320, 400, 560]) {
          final PressureLayout layout = PressureLayout(Size(width, height));
          expect(layout.showsGraph, isTrue, reason: '$width×$height');
          expect(
            layout.graph.height,
            greaterThanOrEqualTo(PressureLayout.minGraphHeight - 0.01),
            reason: '$width×$height',
          );
          expect(
            layout.tube.height,
            greaterThanOrEqualTo(PressureLayout.minTubeHeight),
            reason: '$width×$height',
          );
          expect(layout.tube.top, PressureLayout.captionRow);
          expect(layout.band.top, greaterThan(layout.tube.bottom));
          expect(layout.legendTop, greaterThan(layout.band.bottom));
          expect(layout.graph.top, greaterThan(layout.legendTop));
          expect(layout.graph.bottom, lessThanOrEqualTo(height));
        }
      }
    });

    test('kanvas sangat pendek menyembunyikan grafik alih-alih menumpuk label', () {
      final PressureLayout layout = PressureLayout(const Size(288, 190));
      expect(layout.showsGraph, isFalse);
      expect(layout.tube.height, PressureLayout.minTubeHeight);
    });

    test('tabung memakai tinggi pilihan saat ruang cukup', () {
      final PressureLayout layout = PressureLayout(const Size(380, 560));
      expect(layout.tube.height, closeTo(560 * 0.27, 0.01));
    });
  });

  group('legenda Reflection menghindari dinding', () {
    testWidgets('memilih sudut dan susunan legenda yang tidak dilalui dinding', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      final List<LegendItem> items = <LegendItem>[
        LegendItem('Datang', (Canvas c, Offset o) {}),
        LegendItem('Pantul', (Canvas c, Offset o) {}),
      ];
      for (final Size size in <Size>[
        const Size(380, 330),
        const Size(377, 250),
        const Size(288, 200),
        const Size(700, 300),
      ]) {
        final WorldView view = ReflectionPainter.viewFor(size);
        for (final double distance in <double>[0.5, 0.75, 1.0, 1.5, 2.0, 2.5, 3.0]) {
          final ReflectionPainter painter = ReflectionPainter(
            params: const ReflectionParams().copyWith(wallDistance: distance),
            pulses: const <double>[],
            clock: clock,
          );
          final ({Offset anchor, bool stacked}) placement = painter.legendPlacement(view, items);
          final Size legend = measureLegend(items, stacked: placement.stacked);
          final Rect box =
              Offset(placement.anchor.dx, placement.anchor.dy - legend.height) & legend;
          final Offset a = view.toPixel(painter.params.geometry.wallStart);
          final Offset b = view.toPixel(painter.params.geometry.wallEnd);
          for (int i = 0; i <= 50; i++) {
            expect(
              box.contains(Offset.lerp(a, b, i / 50)!),
              isFalse,
              reason: 'kanvas $size, dinding $distance m menembus legenda',
            );
          }
          expect(view.area.contains(box.topLeft) && view.area.contains(box.bottomRight), isTrue);
        }
      }
    });

    test('legenda bersusun lebih sempit dan lebih tinggi dari legenda sebaris', () {
      final List<LegendItem> items = <LegendItem>[
        LegendItem('Datang', (Canvas c, Offset o) {}),
        LegendItem('Pantul', (Canvas c, Offset o) {}),
      ];
      final Size row = measureLegend(items);
      final Size stacked = measureLegend(items, stacked: true);
      expect(stacked.width, lessThan(row.width * 0.7));
      expect(stacked.height, greaterThan(row.height * 1.6));
    });
  });

  group('label Reflection di margin kanan', () {
    testWidgets('kanvas lebar-pendek memindahkan θ dan skala ke margin; kanvas potret tidak', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      final ReflectionPainter painter = ReflectionPainter(
        params: const ReflectionParams(),
        pulses: const <double>[],
        clock: clock,
      );
      bool dark(Rgb c) => c.r < 90 && c.g < 110 && c.b < 140;

      const ui.Size wide = ui.Size(760, 260);
      final Rect wideArea = ReflectionPainter.viewFor(wide).area;
      final Pixels widePixels = await renderPainter(tester, painter, wide);
      final Rect wideMargin = Rect.fromLTRB(
        wideArea.right + 6,
        wideArea.top + 30,
        wide.width,
        wideArea.top + 110,
      );
      expect(widePixels.count(wideMargin, dark), greaterThan(40));

      const ui.Size tall = ui.Size(380, 330);
      final Rect tallArea = ReflectionPainter.viewFor(tall).area;
      final Pixels tallPixels = await renderPainter(tester, painter, tall);
      final Rect tallMargin = Rect.fromLTRB(tallArea.right + 2, 0, tall.width, tall.height);
      expect(tallPixels.count(tallMargin, dark), 0);
    });
  });

  group('layout lebar', () {
    for (final ui.Size size in <ui.Size>[
      const ui.Size(640, 360),
      const ui.Size(868, 340),
      const ui.Size(1280, 800),
    ]) {
      testWidgets(
        'kanvas dan tombol Mulai terlihat tanpa menggulir (${size.width.toInt()}×${size.height.toInt()})',
        (WidgetTester tester) async {
          final LabHandle lab = await pumpLab(tester, size: size);
          final Rect screen = Offset.zero & size;
          for (final ExperimentMode mode in ExperimentMode.values) {
            final Finder chip = find.widgetWithText(ModeChip, mode.label);
            await tester.ensureVisible(chip);
            await tester.pump();
            await tester.tap(chip);
            await tester.pump();
            final Rect canvas = tester.getRect(
              find
                  .byWidgetPredicate((Widget w) => w is CustomPaint && w.size == Size.infinite)
                  .first,
            );
            final Rect play = tester.getRect(find.widgetWithText(FilledButton, AppStrings.play));
            expect(
              screen.contains(canvas.topLeft) &&
                  screen.contains(canvas.bottomRight - const Offset(1, 1)),
              isTrue,
              reason: '${mode.label}: kanvas $canvas',
            );
            expect(
              screen.contains(play.topLeft) &&
                  screen.contains(play.bottomRight - const Offset(1, 1)),
              isTrue,
              reason: '${mode.label}: tombol $play',
            );
            expect(canvas.height, greaterThanOrEqualTo(140), reason: mode.label);
            if (size.height >= 800) {
              expect(play.top, greaterThan(canvas.bottom), reason: mode.label);
            }
          }
          await disposeLab(tester, lab);
        },
      );
    }
  });

  group('status kanvas tidak menutupi gambar', () {
    for (final (ui.Size size, double scale) in <(ui.Size, double)>[
      (const ui.Size(320, 1400), 1.0),
      (const ui.Size(412, 1400), 1.0),
      (const ui.Size(412, 1600), 2.0),
      (const ui.Size(1280, 800), 1.0),
    ]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()} teks ${(scale * 100).round()}%', (
        WidgetTester tester,
      ) async {
        final LabHandle lab = await pumpLab(tester, size: size, textScale: scale);
        for (final ExperimentMode mode in ExperimentMode.values) {
          final Finder chip = find.widgetWithText(ModeChip, mode.label);
          await tester.ensureVisible(chip);
          await tester.pump();
          await tester.tap(chip);
          await tester.pump();
          final Rect badge = tester.getRect(find.byType(CanvasBadge));
          final Rect canvas = tester.getRect(
            find.byWidgetPredicate((Widget w) => w is CustomPaint && w.size == Size.infinite).first,
          );
          expect(badge.bottom, lessThanOrEqualTo(canvas.top + 0.5), reason: mode.label);
          expect(canvas.height, greaterThan(150), reason: mode.label);
          expect(tester.takeException(), isNull, reason: mode.label);
        }
        await disposeLab(tester, lab);
      });
    }
  });
}
