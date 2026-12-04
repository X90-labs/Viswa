import 'dart:typed_data';

import 'package:app/core/audio/sfx.dart';
import 'package:app/core/audio/sfx_synth.dart';
import 'package:app/core/audio/soloud_host.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_sfx_engine.dart';

void main() {
  group('SfxController', () {
    test('inisialisasi malas lalu memutar peristiwa dengan volume bawaan', () async {
      final FakeSfxEngine engine = FakeSfxEngine();
      final SfxController sfx = SfxController(engine);
      addTearDown(sfx.dispose);
      expect(engine.initializeCalls, 0);
      await sfx.play(SfxEvent.correct);
      expect(engine.initializeCalls, 1);
      expect(engine.played, <SfxEvent>[SfxEvent.correct]);
      expect(engine.volumes.single, SfxDefaults.volume);
      await sfx.play(SfxEvent.incorrect);
      expect(engine.initializeCalls, 1);
      expect(engine.played, <SfxEvent>[SfxEvent.correct, SfxEvent.incorrect]);
    });

    test('setiap peristiwa wajib dapat diputar: benar, salah, waktu habis, selesai', () async {
      final FakeSfxEngine engine = FakeSfxEngine();
      final SfxController sfx = SfxController(engine);
      addTearDown(sfx.dispose);
      for (final SfxEvent event in SfxEvent.values) {
        await sfx.play(event);
      }
      expect(engine.played, SfxEvent.values);
    });

    test('dimatikan: tidak ada suara dan mesin tidak diinisialisasi', () async {
      final FakeSfxEngine engine = FakeSfxEngine();
      final SfxController sfx = SfxController(engine, enabled: false);
      addTearDown(sfx.dispose);
      await sfx.play(SfxEvent.tap);
      expect(engine.played, isEmpty);
      expect(engine.initializeCalls, 0);
      sfx.setEnabled(true);
      await sfx.play(SfxEvent.tap);
      expect(engine.played, <SfxEvent>[SfxEvent.tap]);
    });

    test('mematikan suara menghentikan putaran yang sedang berjalan', () async {
      final FakeSfxEngine engine = FakeSfxEngine();
      final SfxController sfx = SfxController(engine);
      addTearDown(sfx.dispose);
      await sfx.play(SfxEvent.tap);
      sfx.toggle();
      expect(sfx.enabled, isFalse);
      expect(engine.stopCalls, 1);
      await sfx.play(SfxEvent.tap);
      expect(engine.played, hasLength(1));
    });

    test('mesin tidak tersedia: tidak pernah memutar dan tidak melempar galat', () async {
      final FakeSfxEngine engine = FakeSfxEngine(available: false);
      final SfxController sfx = SfxController(engine);
      addTearDown(sfx.dispose);
      await sfx.play(SfxEvent.correct);
      await sfx.play(SfxEvent.correct);
      expect(sfx.availability, SfxAvailability.unavailable);
      expect(sfx.isAudible, isFalse);
      expect(engine.initializeCalls, 1);
      expect(engine.played, isEmpty);
    });

    test('kegagalan memutar dicatat dan tidak melempar', () async {
      final FakeSfxEngine engine = FakeSfxEngine(failOnPlay: true);
      final SfxController sfx = SfxController(engine);
      addTearDown(sfx.dispose);
      await sfx.play(SfxEvent.timeout);
      expect(sfx.failures, 1);
      engine.failOnPlay = false;
      await sfx.play(SfxEvent.timeout);
      expect(engine.played, <SfxEvent>[SfxEvent.timeout]);
    });

    test(
      'latar belakang: suara berhenti, dan tidak ada suara baru atau ulang saat kembali',
      () async {
        final FakeSfxEngine engine = FakeSfxEngine();
        final SfxController sfx = SfxController(engine);
        addTearDown(sfx.dispose);
        await sfx.play(SfxEvent.tap);
        sfx.suspend();
        expect(engine.stopCalls, 1);
        await sfx.play(SfxEvent.correct);
        expect(engine.played, <SfxEvent>[SfxEvent.tap]);
        sfx.resume();
        expect(engine.played, <SfxEvent>[SfxEvent.tap]);
        await sfx.play(SfxEvent.correct);
        expect(engine.played, <SfxEvent>[SfxEvent.tap, SfxEvent.correct]);
      },
    );

    test(
      'permintaan yang menunggu inisialisasi tidak bertumpuk: hanya yang terbaru diputar',
      () async {
        final FakeSfxEngine engine = FakeSfxEngine();
        final SfxController sfx = SfxController(engine);
        addTearDown(sfx.dispose);
        final Future<void> first = sfx.play(SfxEvent.intro);
        final Future<void> second = sfx.play(SfxEvent.transition);
        await Future.wait<void>(<Future<void>>[first, second]);
        expect(engine.played, <SfxEvent>[SfxEvent.transition]);
      },
    );

    test('volume dijepit ke 0..1 dan dibuang saat dispose', () async {
      final FakeSfxEngine engine = FakeSfxEngine();
      final SfxController sfx = SfxController(engine, volume: 3);
      expect(sfx.volume, 1);
      sfx.setVolume(-1);
      expect(sfx.volume, 0);
      sfx.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(engine.disposed, isTrue);
      await sfx.play(SfxEvent.tap);
      expect(engine.played, isEmpty);
    });
  });

  group('SfxSynth', () {
    for (final SfxEvent event in SfxEvent.values) {
      test('${event.name}: WAV PCM16 mono valid, tidak senyap, tidak memotong (clipping)', () {
        final Uint8List wav = SfxSynth.renderWav(event);
        final ByteData data = ByteData.sublistView(wav);
        expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
        expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
        expect(data.getUint16(20, Endian.little), 1);
        expect(data.getUint16(22, Endian.little), 1);
        expect(data.getUint32(24, Endian.little), SfxSynth.sampleRate);
        expect(data.getUint16(34, Endian.little), 16);
        final int bytes = data.getUint32(40, Endian.little);
        expect(wav.length, 44 + bytes);
        expect(data.getUint32(4, Endian.little), 36 + bytes);

        int highest = 0;
        for (int i = 44; i < wav.length; i += 2) {
          highest = highest < data.getInt16(i, Endian.little).abs()
              ? data.getInt16(i, Endian.little).abs()
              : highest;
        }
        expect(highest, greaterThan(3000));
        expect(highest, lessThan(32767 * 0.85));
      });
    }

    test('deterministik: render ulang menghasilkan byte yang sama', () {
      for (final SfxEvent event in SfxEvent.values) {
        expect(SfxSynth.renderWav(event), SfxSynth.renderWav(event));
      }
    });

    test('durasi singkat dan lembut: tidak ada efek lebih dari 1,5 detik', () {
      for (final SfxEvent event in SfxEvent.values) {
        expect(SfxSynth.durationOf(event), lessThan(const Duration(milliseconds: 1500)));
      }
      expect(SfxSynth.durationOf(SfxEvent.tap), lessThan(const Duration(milliseconds: 100)));
    });

    test('nada benar naik dan nada salah turun', () {
      double dominant(SfxEvent event, {required bool first}) {
        final Float64List samples = SfxSynth.renderSamples(event);
        final int window = (SfxSynth.sampleRate * 0.08).round();
        final int start = first
            ? (SfxSynth.sampleRate * 0.02).round()
            : samples.length - window - 200;
        int crossings = 0;
        for (int i = start + 1; i < start + window; i++) {
          if (samples[i - 1] <= 0 && samples[i] > 0) crossings++;
        }
        return crossings / (window / SfxSynth.sampleRate);
      }

      expect(
        dominant(SfxEvent.correct, first: false),
        greaterThan(dominant(SfxEvent.correct, first: true)),
      );
      expect(
        dominant(SfxEvent.incorrect, first: false),
        lessThan(dominant(SfxEvent.incorrect, first: true)),
      );
    });
  });

  group('SoLoudHost (hitung referensi agar suara Lab dan efek tidak saling mematikan)', () {
    test('init sekali untuk banyak pemakai; deinit hanya saat pemakai terakhir melepas', () async {
      int inits = 0;
      int deinits = 0;
      final SoLoudHost host = SoLoudHost(onInit: () async => inits++, onDeinit: () => deinits++);
      await host.acquire();
      await host.acquire();
      expect(inits, 1);
      expect(host.references, 2);
      host.release();
      expect(deinits, 0);
      expect(host.isReady, isTrue);
      host.release();
      expect(deinits, 1);
      expect(host.isReady, isFalse);
      await host.acquire();
      expect(inits, 2);
    });

    test('acquire bersamaan berbagi satu inisialisasi', () async {
      int inits = 0;
      final SoLoudHost host = SoLoudHost(
        onInit: () async {
          inits++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
        },
        onDeinit: () {},
      );
      await Future.wait<void>(<Future<void>>[host.acquire(), host.acquire(), host.acquire()]);
      expect(inits, 1);
      expect(host.references, 3);
    });

    test('init gagal tidak menyisakan referensi dan boleh dicoba lagi', () async {
      int attempts = 0;
      final SoLoudHost host = SoLoudHost(
        onInit: () async {
          attempts++;
          if (attempts == 1) throw StateError('tidak ada perangkat audio');
        },
        onDeinit: () {},
      );
      await expectLater(host.acquire(), throwsStateError);
      expect(host.references, 0);
      await host.acquire();
      expect(host.isReady, isTrue);
      expect(attempts, 2);
    });

    test('release berlebih diabaikan', () {
      final SoLoudHost host = SoLoudHost(onInit: () async {}, onDeinit: () {});
      host.release();
      expect(host.references, 0);
    });
  });
}
