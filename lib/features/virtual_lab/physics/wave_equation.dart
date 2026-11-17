import 'dart:math' as math;

import 'wave_calculator.dart';

class WaveEquation {
  WaveEquation({
    required this.amplitude,
    required this.frequency,
    this.speed = WaveCalculator.soundSpeed,
    this.phase = 0,
  }) : wavelength = WaveCalculator.wavelength(frequency: frequency, speed: speed),
       period = WaveCalculator.period(frequency),
       angularFrequency = WaveCalculator.angularFrequency(frequency),
       waveNumber = WaveCalculator.waveNumber(
         WaveCalculator.wavelength(frequency: frequency, speed: speed),
       ) {
    if (!amplitude.isFinite || amplitude < 0) {
      throw ArgumentError.value(amplitude, 'amplitude', 'tidak boleh negatif');
    }
    if (!phase.isFinite) {
      throw ArgumentError.value(phase, 'phase', 'harus terbatas');
    }
  }

  final double amplitude;

  final double frequency;

  final double speed;

  final double phase;

  final double wavelength;

  final double period;

  final double angularFrequency;

  final double waveNumber;

  double phaseAt(double x, double t) => waveNumber * x - angularFrequency * t + phase;

  double displacement(double x, double t) => amplitude * math.sin(phaseAt(x, t));

  double nextCrestAtOrAfter(double from, double t) {
    final double base = (math.pi / 2 + angularFrequency * t - phase) / waveNumber;
    final double n = ((from - base) / wavelength).ceilToDouble();
    return base + n * wavelength;
  }

  double nearestCrest(double x, double t) {
    final double base = (math.pi / 2 + angularFrequency * t - phase) / waveNumber;
    final double n = ((x - base) / wavelength).roundToDouble();
    return base + n * wavelength;
  }

  double nearestCrestTime(double x, double tau) {
    final double base = (waveNumber * x + phase - math.pi / 2) / angularFrequency;
    final double n = ((base - tau) / period).roundToDouble();
    return base - n * period;
  }
}
