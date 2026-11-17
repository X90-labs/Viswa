enum ExperimentMode {
  intro('Intro'),
  measure('Measure'),
  twoSources('Two Sources'),
  reflection('Reflection'),
  airPressure('Air Pressure');

  const ExperimentMode(this.label);

  final String label;
}
