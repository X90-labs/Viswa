import 'package:app/core/audio/sfx.dart';

class FakeSfxEngine implements SfxEngine {
  FakeSfxEngine({this.available = true, this.failOnPlay = false});

  bool available;
  bool failOnPlay;
  int initializeCalls = 0;
  int stopCalls = 0;
  bool disposed = false;
  final List<SfxEvent> played = <SfxEvent>[];
  final List<double> volumes = <double>[];

  @override
  Future<bool> initialize() async {
    initializeCalls++;
    return available;
  }

  @override
  Future<void> play(SfxEvent event, {required double volume}) async {
    if (failOnPlay) throw StateError('perangkat suara gagal');
    played.add(event);
    volumes.add(volume);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class FakeSfxEngineUnavailable extends FakeSfxEngine {
  FakeSfxEngineUnavailable() : super(available: false);
}
