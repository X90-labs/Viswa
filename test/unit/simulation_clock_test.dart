import 'package:app/features/virtual_lab/engine/simulation_clock.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_audio_engine.dart';

Future<void> _usingClock(
  TickerProvider vsync,
  Future<void> Function(SimulationClock clock) body,
) async {
  final SimulationClock clock = SimulationClock(vsync: vsync);
  try {
    await body(clock);
  } finally {
    clock.dispose();
  }
}

Future<void> _pumpFor(WidgetTester tester, int frames, Duration step) async {
  for (int i = 0; i < frames; i++) {
    await tester.pump(step);
  }
}

void main() {
  group('SimulationClock.advanceBy', () {
    testWidgets('waktu fisik = waktu dinding × kecepatan / 1000', (WidgetTester tester) async {
      await _usingClock(tester, (SimulationClock clock) async {
        clock.advanceBy(const Duration(milliseconds: 100));
        expect(clock.physicalSeconds, closeTo(0.0001, 1e-15));
        expect(clock.slowdownFactor, 1000);

        clock.setSpeedMultiplier(0.5);
        clock.advanceBy(const Duration(milliseconds: 100));
        expect(clock.physicalSeconds, closeTo(0.0001 + 0.00005, 1e-15));
        expect(clock.slowdownFactor, 2000);

        clock.setSpeedMultiplier(0.25);
        expect(clock.slowdownFactor, 4000);
      });
    });

    testWidgets('hasil tidak bergantung pada frame rate perangkat', (WidgetTester tester) async {
      Future<double> total(int framesPerSecond) async {
        double result = 0;
        await _usingClock(tester, (SimulationClock clock) async {
          final Duration frame = Duration(
            microseconds: Duration.microsecondsPerSecond ~/ framesPerSecond,
          );
          for (int i = 0; i < framesPerSecond; i++) {
            clock.advanceBy(frame);
          }
          result = clock.physicalSeconds;
        });
        return result;
      }

      final double at25 = await total(25);
      final double at50 = await total(50);
      final double at100 = await total(100);
      final double at125 = await total(125);
      expect(at25, closeTo(0.001, 1e-12));
      expect(at50, closeTo(at25, 1e-12));
      expect(at100, closeTo(at25, 1e-12));
      expect(at125, closeTo(at25, 1e-12));
    });

    testWidgets('lonjakan delta dibatasi agar waktu tidak melompat', (WidgetTester tester) async {
      await _usingClock(tester, (SimulationClock clock) async {
        clock.advanceBy(const Duration(seconds: 5));
        expect(clock.physicalSeconds, closeTo(0.1 / 1000, 1e-15));
      });
    });

    testWidgets('delta negatif dan pilihan kecepatan tak dikenal ditolak', (
      WidgetTester tester,
    ) async {
      await _usingClock(tester, (SimulationClock clock) async {
        expect(() => clock.advanceBy(const Duration(milliseconds: -1)), throwsArgumentError);
        expect(() => clock.setSpeedMultiplier(2), throwsArgumentError);
        expect(() => clock.stepPhysical(-1), throwsArgumentError);
      });
    });

    testWidgets('memberi tahu pendengar pada setiap kemajuan', (WidgetTester tester) async {
      await _usingClock(tester, (SimulationClock clock) async {
        int notifications = 0;
        clock.addListener(() => notifications++);
        clock.advanceBy(const Duration(milliseconds: 16));
        clock.advanceBy(const Duration(milliseconds: 16));
        expect(notifications, 2);
      });
    });
  });

  group('SimulationClock dengan Ticker', () {
    testWidgets('berjalan sesuai waktu nyata dan berhenti saat dijeda', (
      WidgetTester tester,
    ) async {
      await _usingClock(tester, (SimulationClock clock) async {
        expect(clock.isRunning, isFalse);

        clock.start();
        expect(clock.isRunning, isTrue);
        await _pumpFor(tester, 20, const Duration(milliseconds: 50));
        final double running = clock.physicalSeconds;
        expect(running, inInclusiveRange(0.0009, 0.00101));

        clock.pause();
        expect(clock.isRunning, isFalse);
        await tester.pump(const Duration(milliseconds: 500));
        expect(clock.physicalSeconds, running);
      });
    });

    testWidgets('start berulang tidak menggandakan ticker maupun kecepatan', (
      WidgetTester tester,
    ) async {
      final CountingTickerProvider provider = CountingTickerProvider();
      await _usingClock(provider, (SimulationClock clock) async {
        clock.start();
        clock.start();
        clock.start();
        expect(provider.created, 1);
        await _pumpFor(tester, 20, const Duration(milliseconds: 50));
        expect(clock.physicalSeconds, inInclusiveRange(0.0009, 0.00101));
      });
    });

    testWidgets('dilanjutkan setelah jeda tanpa lonjakan waktu', (WidgetTester tester) async {
      await _usingClock(tester, (SimulationClock clock) async {
        clock.start();
        await _pumpFor(tester, 10, const Duration(milliseconds: 50));
        clock.pause();
        final double before = clock.physicalSeconds;

        await tester.pump(const Duration(seconds: 30));
        clock.start();
        await _pumpFor(tester, 10, const Duration(milliseconds: 50));
        final double gained = clock.physicalSeconds - before;
        expect(gained, inInclusiveRange(0.00035, 0.00051));
      });
    });

    testWidgets('reset mengembalikan waktu ke nol dan menghentikan ticker', (
      WidgetTester tester,
    ) async {
      await _usingClock(tester, (SimulationClock clock) async {
        clock.start();
        await _pumpFor(tester, 5, const Duration(milliseconds: 50));
        expect(clock.physicalSeconds, greaterThan(0));
        clock.reset();
        expect(clock.physicalSeconds, 0);
        expect(clock.isRunning, isFalse);
      });
    });

    testWidgets('setelah dispose, start dan pause tidak melempar', (WidgetTester tester) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      clock.dispose();
      expect(clock.start, returnsNormally);
      expect(clock.pause, returnsNormally);
      expect(clock.reset, returnsNormally);
    });
  });
}
