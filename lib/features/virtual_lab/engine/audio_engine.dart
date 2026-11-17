enum AudioStatus { off, preparing, on, unsupported }

class ToneSpec {
  const ToneSpec({required this.frequency, required this.gain});

  final double frequency;
  final double gain;

  @override
  bool operator ==(Object other) =>
      other is ToneSpec && other.frequency == frequency && other.gain == gain;

  @override
  int get hashCode => Object.hash(frequency, gain);

  @override
  String toString() => 'ToneSpec($frequency Hz, gain $gain)';
}

class AudioAvailability {
  const AudioAvailability.supported() : isSupported = true, reason = null;

  const AudioAvailability.unsupported(this.reason) : isSupported = false;

  final bool isSupported;
  final String? reason;
}

abstract final class AudioLimits {
  static const double masterVolume = 0.35;
  static const double minFrequency = 100;
  static const double maxFrequency = 2000;
  static const Duration fade = Duration(milliseconds: 40);

  static double gainFor(double amplitudePercent, {int voices = 1}) {
    if (amplitudePercent.isNaN) return 0;
    final double fraction = (amplitudePercent.clamp(0, 100)) / 100;
    return fraction / voices;
  }

  static double clampFrequency(double frequency) =>
      frequency.clamp(minFrequency, maxFrequency).toDouble();
}

abstract interface class AudioEngine {
  bool get isPlaying;

  Future<AudioAvailability> initialize();

  Future<void> start(List<ToneSpec> tones);

  void update(List<ToneSpec> tones);

  Future<void> stop();

  Future<void> dispose();
}
