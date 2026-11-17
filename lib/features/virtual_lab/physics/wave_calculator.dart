import 'dart:math' as math;

abstract final class WaveCalculator {
  static const double soundSpeed = 343;

  static double period(double frequency) {
    _requirePositive('frequency', frequency);
    return 1 / frequency;
  }

  static double frequencyFromPeriod(double period) {
    _requirePositive('period', period);
    return 1 / period;
  }

  static double wavelength({required double frequency, double speed = soundSpeed}) {
    _requirePositive('frequency', frequency);
    _requirePositive('speed', speed);
    return speed / frequency;
  }

  static double speed({required double frequency, required double wavelength}) {
    _requirePositive('frequency', frequency);
    _requirePositive('wavelength', wavelength);
    return frequency * wavelength;
  }

  static double speedFromPeriod({required double wavelength, required double period}) {
    _requirePositive('wavelength', wavelength);
    _requirePositive('period', period);
    return wavelength / period;
  }

  static double angularFrequency(double frequency) {
    _requirePositive('frequency', frequency);
    return 2 * math.pi * frequency;
  }

  static double waveNumber(double wavelength) {
    _requirePositive('wavelength', wavelength);
    return 2 * math.pi / wavelength;
  }

  static void _requirePositive(String name, double value) {
    if (!value.isFinite || value <= 0) {
      throw ArgumentError.value(value, name, 'harus bilangan positif yang terbatas');
    }
  }
}
