import 'package:flutter/foundation.dart';

enum SfxEvent {
  intro('Pengantar'),
  transition('Transisi'),
  tap('Ketukan'),
  roleSelect('Pilih peran'),
  correct('Benar'),
  incorrect('Kurang tepat'),
  timeout('Waktu habis'),
  complete('Selesai');

  const SfxEvent(this.label);

  final String label;
}

enum SfxAvailability { unknown, ready, unavailable }

abstract interface class SfxEngine {
  Future<bool> initialize();

  Future<void> play(SfxEvent event, {required double volume});

  Future<void> stop();

  Future<void> dispose();
}

abstract final class SfxDefaults {
  static const double volume = 0.8;
}

class SfxController extends ChangeNotifier {
  SfxController(this._engine, {bool enabled = true, double volume = SfxDefaults.volume}) {
    _enabled = enabled;
    _volume = volume.clamp(0.0, 1.0).toDouble();
  }

  final SfxEngine _engine;
  bool _enabled = true;
  double _volume = SfxDefaults.volume;
  bool _suspended = false;
  bool _disposed = false;
  int _sequence = 0;
  SfxAvailability _availability = SfxAvailability.unknown;
  Future<void>? _initialization;
  int _failures = 0;

  bool get enabled => _enabled;

  double get volume => _volume;

  bool get suspended => _suspended;

  SfxAvailability get availability => _availability;

  int get failures => _failures;

  bool get isAudible => _enabled && _availability != SfxAvailability.unavailable;

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    if (!value) {
      _sequence++;
      _stopQuietly();
    }
    notifyListeners();
  }

  void toggle() => setEnabled(!_enabled);

  void setVolume(double value) {
    final double next = value.clamp(0.0, 1.0).toDouble();
    if (next == _volume) return;
    _volume = next;
    notifyListeners();
  }

  Future<void> warmUp() => _ensureReady();

  Future<void> play(SfxEvent event) async {
    if (_disposed || !_enabled || _suspended) return;
    final int ticket = ++_sequence;
    await _ensureReady();
    if (_disposed || !_enabled || _suspended) return;
    if (_availability != SfxAvailability.ready) return;
    if (ticket != _sequence) return;
    try {
      await _engine.play(event, volume: _volume);
    } catch (error) {
      _failures++;
      debugPrint('Efek suara ${event.name} gagal: $error');
    }
  }

  void suspend() {
    if (_suspended) return;
    _suspended = true;
    _sequence++;
    _stopQuietly();
  }

  void resume() {
    _suspended = false;
  }

  Future<void> _ensureReady() {
    if (_availability != SfxAvailability.unknown) return Future<void>.value();
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      final bool ok = await _engine.initialize();
      _availability = ok ? SfxAvailability.ready : SfxAvailability.unavailable;
    } catch (error) {
      debugPrint('Inisialisasi efek suara gagal: $error');
      _availability = SfxAvailability.unavailable;
    }
    if (!_disposed) notifyListeners();
  }

  void _stopQuietly() {
    if (_availability != SfxAvailability.ready) return;
    _engine.stop().catchError((Object error) {
      debugPrint('Menghentikan efek suara gagal: $error');
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _sequence++;
    _engine.dispose().catchError((Object error) {
      debugPrint('Membuang mesin efek suara gagal: $error');
    });
    super.dispose();
  }
}

class SilentSfxEngine implements SfxEngine {
  const SilentSfxEngine();

  @override
  Future<bool> initialize() async => false;

  @override
  Future<void> play(SfxEvent event, {required double volume}) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
