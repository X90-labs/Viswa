class MeasurementResult {
  const MeasurementResult({
    required this.configuredFrequency,
    this.wavelength,
    this.wavelengthUncertainty,
    this.period,
    this.periodUncertainty,
    this.frequency,
    this.frequencyUncertainty,
    this.speed,
    this.speedUncertainty,
    this.speedDeviationPercent,
  });

  final double configuredFrequency;
  final double? wavelength;
  final double? wavelengthUncertainty;
  final double? period;
  final double? periodUncertainty;
  final double? frequency;
  final double? frequencyUncertainty;
  final double? speed;
  final double? speedUncertainty;
  final double? speedDeviationPercent;

  bool get isEmpty => wavelength == null && period == null;

  @override
  bool operator ==(Object other) =>
      other is MeasurementResult &&
      other.configuredFrequency == configuredFrequency &&
      other.wavelength == wavelength &&
      other.wavelengthUncertainty == wavelengthUncertainty &&
      other.period == period &&
      other.periodUncertainty == periodUncertainty &&
      other.speed == speed &&
      other.speedUncertainty == speedUncertainty;

  @override
  int get hashCode => Object.hash(
    configuredFrequency,
    wavelength,
    wavelengthUncertainty,
    period,
    periodUncertainty,
    speed,
    speedUncertainty,
  );
}
