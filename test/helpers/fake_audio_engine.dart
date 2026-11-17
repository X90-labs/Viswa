import 'dart:async';

import 'package:app/features/virtual_lab/engine/audio_engine.dart';
import 'package:flutter/scheduler.dart';

class FakeAudioEngine implements AudioEngine {
  FakeAudioEngine({
    this.availability = const AudioAvailability.supported(),
    this.failOnStart = false,
  });

  AudioAvailability availability;
  bool failOnStart;
  Completer<void>? startGate;

  int initializeCalls = 0;
  int startCalls = 0;
  int stopCalls = 0;
  int updateCalls = 0;
  bool disposed = false;
  List<ToneSpec> lastTones = const <ToneSpec>[];
  bool _playing = false;

  @override
  bool get isPlaying => _playing;

  @override
  Future<AudioAvailability> initialize() async {
    initializeCalls++;
    return availability;
  }

  @override
  Future<void> start(List<ToneSpec> tones) async {
    startCalls++;
    if (failOnStart) throw StateError('perangkat audio gagal');
    final Completer<void>? gate = startGate;
    if (gate != null) await gate.future;
    lastTones = tones;
    _playing = true;
  }

  @override
  void update(List<ToneSpec> tones) {
    updateCalls++;
    lastTones = tones;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _playing = false;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    _playing = false;
  }
}

class CountingTickerProvider implements TickerProvider {
  int created = 0;
  final List<Ticker> tickers = <Ticker>[];

  @override
  Ticker createTicker(TickerCallback onTick) {
    created++;
    final Ticker ticker = Ticker(onTick);
    tickers.add(ticker);
    return ticker;
  }
}
