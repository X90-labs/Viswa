import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../domain/lab_world.dart';

class SimulationClock extends ChangeNotifier {
  SimulationClock({
    required TickerProvider vsync,
    this.maxFrameDelta = const Duration(milliseconds: 100),
  }) {
    _ticker = vsync.createTicker(_onTick);
  }

  static const List<double> speedOptions = <double>[0.25, 0.5, 1];

  final Duration maxFrameDelta;

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _physicalSeconds = 0;
  double _speedMultiplier = 1;
  bool _disposed = false;

  double get physicalSeconds => _physicalSeconds;

  double get speedMultiplier => _speedMultiplier;

  double get slowdownFactor => LabWorld.baseSlowdown / _speedMultiplier;

  bool get isRunning => _ticker.isActive;

  void start() {
    if (_disposed || _ticker.isActive) return;
    _lastElapsed = Duration.zero;
    _ticker.start();
    notifyListeners();
  }

  void pause() {
    if (_disposed || !_ticker.isActive) return;
    _ticker.stop();
    notifyListeners();
  }

  void reset() {
    if (_disposed) return;
    if (_ticker.isActive) _ticker.stop();
    _physicalSeconds = 0;
    notifyListeners();
  }

  void setSpeedMultiplier(double multiplier) {
    if (!speedOptions.contains(multiplier)) {
      throw ArgumentError.value(multiplier, 'multiplier', 'tidak termasuk pilihan kecepatan');
    }
    if (multiplier == _speedMultiplier) return;
    _speedMultiplier = multiplier;
    notifyListeners();
  }

  void advanceBy(Duration wallDelta) {
    if (wallDelta.isNegative) {
      throw ArgumentError.value(wallDelta, 'wallDelta', 'tidak boleh negatif');
    }
    final Duration bounded = wallDelta > maxFrameDelta ? maxFrameDelta : wallDelta;
    _physicalSeconds +=
        bounded.inMicroseconds /
        Duration.microsecondsPerSecond *
        _speedMultiplier /
        LabWorld.baseSlowdown;
    notifyListeners();
  }

  void stepPhysical(double seconds) {
    if (!seconds.isFinite || seconds < 0) {
      throw ArgumentError.value(seconds, 'seconds', 'harus bilangan tak negatif');
    }
    _physicalSeconds += seconds;
    notifyListeners();
  }

  void _onTick(Duration elapsed) {
    final Duration delta = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    advanceBy(delta);
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.dispose();
    super.dispose();
  }
}
