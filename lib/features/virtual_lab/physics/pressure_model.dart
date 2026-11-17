import 'dart:math' as math;

import 'wave_calculator.dart';

class PressureModel {
  PressureModel({
    required this.frequency,
    required this.amplitudePercent,
    this.speed = WaveCalculator.soundSpeed,
  }) : wavelength = WaveCalculator.wavelength(frequency: frequency, speed: speed),
       period = WaveCalculator.period(frequency),
       angularFrequency = WaveCalculator.angularFrequency(frequency),
       waveNumber = WaveCalculator.waveNumber(
         WaveCalculator.wavelength(frequency: frequency, speed: speed),
       ) {
    if (!amplitudePercent.isFinite || amplitudePercent < 0 || amplitudePercent > 100) {
      throw ArgumentError.value(amplitudePercent, 'amplitudePercent', 'harus 0 sampai 100');
    }
  }

  static const double maxStrain = 0.8;

  final double frequency;
  final double amplitudePercent;
  final double speed;
  final double wavelength;
  final double period;
  final double angularFrequency;
  final double waveNumber;

  double get amplitudeFraction => amplitudePercent / 100;

  double get displacementAmplitude => amplitudeFraction * maxStrain / waveNumber;

  double _phase(double equilibrium, double t) => waveNumber * equilibrium - angularFrequency * t;

  double displacement(double equilibrium, double t) =>
      displacementAmplitude * math.sin(_phase(equilibrium, t));

  double strain(double equilibrium, double t) =>
      displacementAmplitude * waveNumber * math.cos(_phase(equilibrium, t));

  double relativePressure(double equilibrium, double t) => -strain(equilibrium, t) / maxStrain;

  double relativePressurePercent(double equilibrium, double t) =>
      relativePressure(equilibrium, t) * 100;

  double pistonDisplacement(double t) => displacement(0, t);
}

class ParticleField {
  ParticleField._({
    required this.columns,
    required this.rows,
    required this.length,
    required this.equilibriumX,
    required this.rowFraction,
  });

  factory ParticleField.lattice({
    required double length,
    int columns = 150,
    int rows = 4,
    int seed = 7,
  }) {
    final int count = columns * rows;
    final List<double> xs = List<double>.filled(count, 0);
    final List<double> ys = List<double>.filled(count, 0);
    int state = seed;
    double next() {
      state = (state * 1103515245 + 12345) & 0x7fffffff;
      return state / 0x7fffffff;
    }

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < columns; col++) {
        final int i = row * columns + col;
        xs[i] = (col + 0.5) * length / columns;
        final double jitter = (next() - 0.5) * 0.35 / rows;
        ys[i] = (row + 0.5) / rows + jitter;
      }
    }
    return ParticleField._(
      columns: columns,
      rows: rows,
      length: length,
      equilibriumX: xs,
      rowFraction: ys,
    );
  }

  final int columns;
  final int rows;
  final double length;
  final List<double> equilibriumX;
  final List<double> rowFraction;

  int get count => equilibriumX.length;

  double get spacing => length / columns;
}
