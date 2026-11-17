import 'dart:async';

import 'package:app/core/strings.dart';
import 'package:app/features/virtual_lab/domain/experiment_mode.dart';
import 'package:app/features/virtual_lab/domain/lab_params.dart';
import 'package:app/features/virtual_lab/domain/lab_world.dart';
import 'package:app/features/virtual_lab/domain/measurement_result.dart';
import 'package:app/features/virtual_lab/engine/audio_engine.dart';
import 'package:app/features/virtual_lab/engine/experiment_controller.dart';
import 'package:app/features/virtual_lab/physics/vec2.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_audio_engine.dart';

Future<void> _with(
  Future<void> Function(ExperimentController c, FakeAudioEngine audio, CountingTickerProvider vsync)
  body, {
  FakeAudioEngine? audio,
}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final FakeAudioEngine engine = audio ?? FakeAudioEngine();
  final CountingTickerProvider provider = CountingTickerProvider();
  final ExperimentController controller = ExperimentController(vsync: provider, audio: engine);
  try {
    await body(controller, engine, provider);
  } finally {
    controller.dispose();
  }
}

void main() {
  group('keadaan awal dan pemutaran', () {
    test('mulai di Intro, dijeda, nilai bawaan, suara mati', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        expect(c.mode, ExperimentMode.intro);
        expect(c.isRunning, isFalse);
        expect(c.intro.frequency, 440);
        expect(c.intro.amplitude, 50);
        expect(c.audioStatus, AudioStatus.off);
        expect(c.notice, isNull);
        expect(c.clock.physicalSeconds, 0);
        expect(audio.startCalls, 0);
      });
    });

    test('togglePlay bergantian antara berjalan dan jeda', () async {
      await _with((ExperimentController c, _, _) async {
        c.togglePlay();
        expect(c.isRunning, isTrue);
        c.togglePlay();
        expect(c.isRunning, isFalse);
      });
    });

    test('hanya satu ticker dibuat sepanjang banyak interaksi', () async {
      await _with((ExperimentController c, _, CountingTickerProvider vsync) async {
        for (int i = 0; i < 50; i++) {
          c.setIntroFrequency(100.0 + i * 10);
          c.setIntroAmplitude(i.toDouble());
        }
        c.play();
        c.pause();
        c.play();
        c.selectMode(ExperimentMode.twoSources);
        c.setFrequency1(900);
        c.selectMode(ExperimentMode.airPressure);
        c.reset();
        c.play();
        expect(vsync.created, 1);
      });
    });

    test('memberi tahu pendengar saat parameter berubah', () async {
      await _with((ExperimentController c, _, _) async {
        int notifications = 0;
        c.addListener(() => notifications++);
        c.setIntroFrequency(600);
        c.setIntroAmplitude(20);
        expect(notifications, 2);
      });
    });
  });

  group('ganti mode', () {
    test('menghentikan simulasi lama, mengosongkan waktu, dan mulai dalam keadaan jeda', () async {
      await _with((ExperimentController c, _, _) async {
        c.play();
        c.clock.advanceBy(const Duration(milliseconds: 100));
        expect(c.clock.physicalSeconds, greaterThan(0));

        c.selectMode(ExperimentMode.measure);
        expect(c.mode, ExperimentMode.measure);
        expect(c.isRunning, isFalse);
        expect(c.clock.physicalSeconds, 0);
      });
    });

    test('parameter terakhir tiap mode bertahan selama sesi', () async {
      await _with((ExperimentController c, _, _) async {
        c.setIntroFrequency(800);
        c.selectMode(ExperimentMode.twoSources);
        c.setSeparation(2.0);
        c.selectMode(ExperimentMode.intro);
        expect(c.intro.frequency, 800);
        c.selectMode(ExperimentMode.twoSources);
        expect(c.twoSources.separation, 2.0);
      });
    });

    test('memilih mode yang sama tidak mengatur ulang waktu', () async {
      await _with((ExperimentController c, _, _) async {
        c.clock.advanceBy(const Duration(milliseconds: 50));
        final double before = c.clock.physicalSeconds;
        c.selectMode(ExperimentMode.intro);
        expect(c.clock.physicalSeconds, before);
      });
    });
  });

  group('batas parameter', () {
    test('nilai di luar rentang disesuaikan dan memberi catatan', () async {
      await _with((ExperimentController c, _, _) async {
        c.setIntroFrequency(5000);
        expect(c.intro.frequency, 2000);
        expect(c.notice, AppStrings.clampNotice);

        c.setIntroFrequency(500);
        expect(c.intro.frequency, 500);
        expect(c.notice, isNull);

        c.setIntroAmplitude(-5);
        expect(c.intro.amplitude, 0);
        expect(c.notice, AppStrings.clampNotice);
        c.dismissNotice();
        expect(c.notice, isNull);
      });
    });

    test('NaN ditolak dan tidak pernah diteruskan ke fisika', () async {
      await _with((ExperimentController c, _, _) async {
        expect(() => c.setIntroFrequency(double.nan), throwsArgumentError);
        expect(c.intro.frequency, 440);
      });
    });
  });

  group('reset', () {
    test('hanya mengembalikan mode aktif, dijeda, waktu nol, suara mati', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        c.setIntroFrequency(900);
        c.selectMode(ExperimentMode.measure);
        c.setMeasureFrequency(700);
        c.placeRuler(0.5);
        await c.toggleAudio();
        expect(c.audioStatus, AudioStatus.on);
        c.play();
        c.clock.advanceBy(const Duration(milliseconds: 100));

        c.reset();
        expect(c.measure.frequency, 440);
        expect(c.measure.hasMarkers, isFalse);
        expect(c.isRunning, isFalse);
        expect(c.clock.physicalSeconds, 0);
        expect(c.audioStatus, AudioStatus.off);

        c.selectMode(ExperimentMode.intro);
        expect(c.intro.frequency, 900);
      });
    });
  });

  group('langkah', () {
    test('saat dijeda maju seperempat periode mode aktif', () async {
      await _with((ExperimentController c, _, _) async {
        expect(c.canStep, isTrue);
        c.step();
        expect(c.clock.physicalSeconds, closeTo(1 / 440 / 4, 1e-15));
        c.selectMode(ExperimentMode.twoSources);
        c.setFrequency1(1000);
        c.step();
        expect(c.clock.physicalSeconds, closeTo(1 / 1000 / 4, 1e-15));
      });
    });

    test('diabaikan saat simulasi berjalan', () async {
      await _with((ExperimentController c, _, _) async {
        c.play();
        expect(c.canStep, isFalse);
        c.step();
        expect(c.clock.physicalSeconds, 0);
      });
    });
  });

  group('siklus hidup tab dan aplikasi', () {
    test('pindah tab menjeda dan kembali melanjutkan bila sebelumnya berjalan', () async {
      await _with((ExperimentController c, _, _) async {
        c.play();
        c.suspendForTab();
        expect(c.isRunning, isFalse);
        c.resumeFromTab();
        expect(c.isRunning, isTrue);
      });
    });

    test('kembali ke tab tidak menjalankan simulasi yang sebelumnya dijeda', () async {
      await _with((ExperimentController c, _, _) async {
        c.suspendForTab();
        c.resumeFromTab();
        expect(c.isRunning, isFalse);
      });
    });

    test('suara berhenti saat pindah tab dan tidak pernah menyala otomatis', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        await c.toggleAudio();
        expect(c.audioStatus, AudioStatus.on);
        expect(audio.isPlaying, isTrue);

        c.suspendForTab();
        await Future<void>.delayed(Duration.zero);
        expect(c.audioStatus, AudioStatus.off);
        expect(audio.isPlaying, isFalse);

        c.resumeFromTab();
        await Future<void>.delayed(Duration.zero);
        expect(c.audioStatus, AudioStatus.off);
        expect(audio.isPlaying, isFalse);
      });
    });

    test('aplikasi ke background menjeda, menghentikan suara, dan tidak lanjut otomatis', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        c.play();
        await c.toggleAudio();
        c.onAppBackgrounded();
        await Future<void>.delayed(Duration.zero);
        expect(c.isRunning, isFalse);
        expect(c.audioStatus, AudioStatus.off);
        expect(audio.isPlaying, isFalse);

        c.resumeFromTab();
        expect(c.isRunning, isFalse);
      });
    });
  });

  group('Measure', () {
    test('penanda pertama jadi A, kedua jadi B, berikutnya menggeser yang terdekat', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.measure);
        expect(c.placeRuler(0.5), 0);
        expect(c.placeRuler(2.0), 1);
        expect(c.placeRuler(0.7), 0);
        expect(c.measure.rulerA, 0.7);
        expect(c.measure.rulerB, 2.0);
        expect(c.placeRuler(1.9), 1);
        expect(c.measure.rulerB, 1.9);
      });
    });

    test('menempel ke puncak menempatkan penanda tepat di puncak gelombang', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.measure);
        c.setSnapToCrest(true);
        c.placeRuler(0.5);
        final double x = c.measure.rulerA!;
        expect(c.measure.equation.displacement(x, c.clock.physicalSeconds), closeTo(0.5, 1e-9));

        c.placeTimeMarker(0.3);
        final double tau = c.measure.timeA! * 3 * c.measure.equation.period;
        expect(c.measure.equation.displacement(LabWorld.observationX, tau), closeTo(0.5, 1e-9));
      });
    });

    test('alur lengkap: dua puncak berurutan dan dua puncak waktu memberi v = 343 m/s', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.measure);
        c.setSnapToCrest(true);
        final double lambda = 343 / 440;
        final double period = 1 / 440;

        c.placeRuler(0.5);
        c.placeRuler(c.measure.rulerA! + lambda);
        c.placeTimeMarker(0.05);
        c.placeTimeMarker(c.measure.timeA! + 1 / 3);

        final MeasurementResult result = c.currentObservation;
        expect(result.wavelength, closeTo(lambda, 1e-9));
        expect(result.period, closeTo(period, 1e-9));
        expect(result.speed, closeTo(343, 1e-4));
        expect(result.speedDeviationPercent, closeTo(0, 1e-4));
        expect(result.speedUncertainty, greaterThan(0));
      });
    });

    test('tanpa snap, kesalahan penanda terlihat sebagai deviasi', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.measure);
        final double lambda = 343 / 440;
        c.placeRuler(0.5);
        c.placeRuler(0.5 + lambda * 1.1);
        c.placeTimeMarker(0.1);
        c.placeTimeMarker(0.1 + 1 / 3);
        expect(c.currentObservation.speedDeviationPercent, closeTo(10, 1e-6));
      });
    });

    test('Tandai merekam hanya bila ada pengamatan dan dibatasi delapan catatan', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.measure);
        c.recordMeasurement();
        expect(c.measure.records, isEmpty);

        c.placeRuler(0.4);
        c.placeRuler(1.2);
        for (int i = 0; i < 12; i++) {
          c.recordMeasurement();
        }
        expect(c.measure.records.length, ExperimentController.maxRecords);
        expect(c.measure.records.first.wavelength, closeTo(0.8, 1e-12));
      });
    });

    test('Hapus pengukuran menghapus penanda dan catatan', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.measure);
        c.placeRuler(0.4);
        c.placeRuler(1.2);
        c.recordMeasurement();
        c.clearMeasurements();
        expect(c.measure.hasMarkers, isFalse);
        expect(c.measure.records, isEmpty);
        expect(c.currentObservation.isEmpty, isTrue);
      });
    });

    test('mengubah frekuensi mempertahankan penanda dan memperbarui periode jendela', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.measure);
        c.placeRuler(0.4);
        c.placeTimeMarker(0.2);
        c.placeTimeMarker(0.5);
        final double before = c.currentObservation.period!;
        c.setMeasureFrequency(880);
        expect(c.measure.rulerA, 0.4);
        expect(c.currentObservation.period!, closeTo(before / 2, 1e-12));
      });
    });

    test('resolusi piksel mengikuti lebar kanvas yang dilaporkan', () async {
      await _with((ExperimentController c, _, _) async {
        c.reportPlotWidth(400);
        expect(c.metersPerPixel, closeTo(4.0 / 400, 1e-15));
        c.selectMode(ExperimentMode.measure);
        c.placeRuler(0.4);
        c.placeRuler(1.2);
        expect(c.currentObservation.wavelengthUncertainty, closeTo(0.01, 1e-15));
        c.reportPlotWidth(double.nan);
        c.reportPlotWidth(-3);
        expect(c.plotWidth, 400);
      });
    });

    test('indeks penanda di luar 0 atau 1 ditolak', () async {
      await _with((ExperimentController c, _, _) async {
        expect(() => c.setRuler(2, 1.0), throwsRangeError);
        expect(() => c.setTimeMarker(-1, 0.5), throwsRangeError);
      });
    });
  });

  group('Two Sources', () {
    test('frekuensi tertaut: f₂ mengikuti f₁ dan tidak bisa diubah sendiri', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.twoSources);
        expect(c.twoSources.linkFrequencies, isTrue);
        c.setFrequency1(600);
        expect(c.twoSources.frequency2, 600);
        c.setFrequency2(700);
        expect(c.twoSources.frequency2, 600);
        expect(c.twoSources.secondFrequency, 600);

        c.setLinkFrequencies(false);
        c.setFrequency2(700);
        expect(c.twoSources.secondFrequency, 700);
        expect(c.twoSources.model.sameFrequency, isFalse);

        c.setLinkFrequencies(true);
        expect(c.twoSources.frequency2, c.twoSources.frequency1);
      });
    });

    test('model dibangun dari parameter yang diatur', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.twoSources);
        c.setSeparation(2.0);
        c.setAmplitude1(80);
        c.setAmplitude2(30);
        c.setRelativePhase(90);
        final model = c.twoSources.model;
        expect(model.first.position, const Vec2(-1.0, 0));
        expect(model.second.position, const Vec2(1.0, 0));
        expect(model.first.amplitude, closeTo(0.8, 1e-12));
        expect(model.second.amplitude, closeTo(0.3, 1e-12));
        expect(model.second.phase, closeTo(3.141592653589793 / 2, 1e-12));
      });
    });

    test('pendengar dibatasi di dalam medan', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.twoSources);
        c.setListener(const Vec2(99, -99));
        expect(c.twoSources.listener, const Vec2(2.5, -2.0));
      });
    });
  });

  group('Reflection', () {
    test('penerima digeser ke sisi sumber ketika dinding dimiringkan melewatinya', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.reflection);
        c.setWallDistance(0.5);
        c.setWallAngle(45);
        expect(c.reflection.geometry.isInFront(c.reflection.receiver), isTrue);
        expect(c.notice, contains('Penerima'));
      });
    });

    test('menyeret penerima ke belakang dinding menahannya di sisi sumber', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.reflection);
        c.setReceiver(const Vec2(3.5, 0));
        expect(c.reflection.geometry.isInFront(c.reflection.receiver), isTrue);
      });
    });

    test('Kirim Pulsa hanya aktif di mode Pulsa pada mode Reflection', () async {
      await _with((ExperimentController c, _, _) async {
        c.firePulse();
        expect(c.pulses, isEmpty);

        c.selectMode(ExperimentMode.reflection);
        expect(c.canFirePulse, isFalse);
        c.firePulse();
        expect(c.pulses, isEmpty);

        c.setReflectionMode(ReflectionWaveMode.pulse);
        expect(c.canFirePulse, isTrue);
        c.firePulse();
        expect(c.pulses.length, 1);
        expect(c.isRunning, isTrue);
      });
    });

    test('pulsa lama yang sudah keluar medan dibuang dan jumlah aktif dibatasi', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.reflection);
        c.setReflectionMode(ReflectionWaveMode.pulse);
        c.firePulse();
        c.clock.stepPhysical(1.0);
        c.firePulse();
        expect(c.pulses.length, 1);
        expect(c.pulses.first, closeTo(c.clock.physicalSeconds, 1e-12));

        for (int i = 0; i < 10; i++) {
          c.clock.stepPhysical(0.0001);
          c.firePulse();
        }
        expect(c.pulses.length, ExperimentController.maxPulses);
      });
    });

    test('kembali ke mode Kontinu menghapus pulsa', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.reflection);
        c.setReflectionMode(ReflectionWaveMode.pulse);
        c.firePulse();
        c.setReflectionMode(ReflectionWaveMode.continuous);
        expect(c.pulses, isEmpty);
      });
    });

    test('Reflection tidak memakai suara', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        c.selectMode(ExperimentMode.reflection);
        expect(c.supportsAudio, isFalse);
        await c.toggleAudio();
        expect(c.audioStatus, AudioStatus.off);
        expect(audio.initializeCalls, 0);
      });
    });
  });

  group('Air Pressure', () {
    test('parameter dibatasi dan probe dipetakan ke tabung', () async {
      await _with((ExperimentController c, _, _) async {
        c.selectMode(ExperimentMode.airPressure);
        c.setPressureFrequency(50);
        expect(c.pressure.frequency, 100);
        c.setPressureAmplitude(150);
        expect(c.pressure.amplitude, 100);
        c.setProbeX(9);
        expect(c.pressure.probeX, 4);
        c.setShowParticlePaths(true);
        expect(c.pressure.showParticlePaths, isTrue);
        expect(c.pressure.model.amplitudePercent, 100);
      });
    });
  });

  group('audio', () {
    test('tidak pernah menyala otomatis', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        c.play();
        c.setIntroFrequency(1000);
        expect(c.audioStatus, AudioStatus.off);
        expect(audio.startCalls, 0);
        expect(audio.initializeCalls, 0);
      });
    });

    test('menyalakan memulai nada sesuai f dan A, inisialisasi hanya sekali', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        await c.toggleAudio();
        expect(c.audioStatus, AudioStatus.on);
        expect(audio.lastTones, <ToneSpec>[const ToneSpec(frequency: 440, gain: 0.5)]);

        await c.toggleAudio();
        expect(c.audioStatus, AudioStatus.off);
        expect(audio.isPlaying, isFalse);

        await c.toggleAudio();
        expect(c.audioStatus, AudioStatus.on);
        expect(audio.initializeCalls, 1);
        expect(audio.startCalls, 2);
      });
    });

    test('mengubah parameter saat suara aktif memperbarui nada, bukan memulai ulang', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        await c.toggleAudio();
        final int starts = audio.startCalls;
        c.setIntroFrequency(880);
        c.setIntroAmplitude(100);
        expect(audio.lastTones, <ToneSpec>[const ToneSpec(frequency: 880, gain: 1.0)]);
        expect(audio.updateCalls, 2);
        expect(audio.startCalls, starts);
      });
    });

    test('mengubah parameter saat suara mati tidak menyentuh mesin audio', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        c.setIntroFrequency(880);
        expect(audio.updateCalls, 0);
      });
    });

    test('amplitudo nol memberi gain nol tetapi suara tetap aktif', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        c.setIntroAmplitude(0);
        await c.toggleAudio();
        expect(c.audioStatus, AudioStatus.on);
        expect(audio.lastTones.single.gain, 0);
      });
    });

    test('Two Sources memainkan dua nada dengan gain terbagi', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        c.selectMode(ExperimentMode.twoSources);
        c.setLinkFrequencies(false);
        c.setFrequency1(440);
        c.setFrequency2(450);
        c.setAmplitude1(100);
        c.setAmplitude2(60);
        await c.toggleAudio();
        expect(audio.lastTones, <ToneSpec>[
          const ToneSpec(frequency: 440, gain: 0.5),
          const ToneSpec(frequency: 450, gain: 0.3),
        ]);
      });
    });

    test(
      'perangkat tanpa dukungan: status tidak didukung dan tombol berikutnya diabaikan',
      () async {
        final FakeAudioEngine engine = FakeAudioEngine(
          availability: const AudioAvailability.unsupported('tidak ada perangkat'),
        );
        await _with((ExperimentController c, FakeAudioEngine audio, _) async {
          await c.toggleAudio();
          expect(c.audioStatus, AudioStatus.unsupported);
          expect(c.audioMessage, 'tidak ada perangkat');
          await c.toggleAudio();
          expect(audio.initializeCalls, 1);
          expect(audio.startCalls, 0);
        }, audio: engine);
      },
    );

    test(
      'kegagalan saat memulai ditangani sebagai tidak didukung, simulasi visual tetap jalan',
      () async {
        final FakeAudioEngine engine = FakeAudioEngine(failOnStart: true);
        await _with((ExperimentController c, _, _) async {
          await c.toggleAudio();
          expect(c.audioStatus, AudioStatus.unsupported);
          expect(c.audioMessage, contains('perangkat audio gagal'));
          c.play();
          expect(c.isRunning, isTrue);
        }, audio: engine);
      },
    );

    test('ganti mode saat suara aktif menghentikan suara', () async {
      await _with((ExperimentController c, FakeAudioEngine audio, _) async {
        await c.toggleAudio();
        c.selectMode(ExperimentMode.measure);
        await Future<void>.delayed(Duration.zero);
        expect(c.audioStatus, AudioStatus.off);
        expect(audio.isPlaying, isFalse);
      });
    });

    test(
      'mengetuk saat menyiapkan diabaikan, dan pindah mode saat menyiapkan membatalkan suara',
      () async {
        final FakeAudioEngine engine = FakeAudioEngine()..startGate = Completer<void>();
        await _with((ExperimentController c, FakeAudioEngine audio, _) async {
          final Future<void> pending = c.toggleAudio();
          await Future<void>.delayed(Duration.zero);
          expect(c.audioStatus, AudioStatus.preparing);

          await c.toggleAudio();
          expect(audio.startCalls, 1);

          c.selectMode(ExperimentMode.measure);
          expect(c.audioStatus, AudioStatus.off);

          audio.startGate!.complete();
          await pending;
          expect(c.audioStatus, AudioStatus.off);
          expect(audio.isPlaying, isFalse);
        }, audio: engine);
      },
    );

    test('dispose melepas mesin audio', () async {
      final FakeAudioEngine engine = FakeAudioEngine();
      await _with((ExperimentController c, _, _) async {
        await c.toggleAudio();
      }, audio: engine);
      await Future<void>.delayed(Duration.zero);
      expect(engine.disposed, isTrue);
      expect(engine.isPlaying, isFalse);
    });
  });
}
