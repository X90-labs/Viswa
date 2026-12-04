import 'dart:math' as math;
import 'dart:typed_data';

import 'sfx.dart';

class _Note {
  const _Note(
    this.frequency,
    this.start,
    this.length, {
    this.gain = 1,
    this.glideTo,
    this.attack = 0.008,
  });

  final double frequency;
  final double start;
  final double length;
  final double gain;
  final double? glideTo;
  final double attack;
}

abstract final class SfxSynth {
  static const int sampleRate = 22050;
  static const double peak = 0.8;

  static const double _c5 = 523.25;
  static const double _e5 = 659.25;
  static const double _g5 = 783.99;
  static const double _c6 = 1046.5;

  static final Map<SfxEvent, List<_Note>> _scores = <SfxEvent, List<_Note>>{
    SfxEvent.intro: const <_Note>[
      _Note(392.0, 0.00, 0.50, gain: 0.55, attack: 0.06),
      _Note(587.33, 0.16, 0.55, gain: 0.5, attack: 0.06),
      _Note(783.99, 0.34, 0.70, gain: 0.45, attack: 0.07),
    ],
    SfxEvent.transition: const <_Note>[
      _Note(380.0, 0.00, 0.22, gain: 0.5, glideTo: 640.0, attack: 0.05),
    ],
    SfxEvent.tap: const <_Note>[_Note(1180.0, 0.00, 0.05, gain: 0.7, attack: 0.002)],
    SfxEvent.roleSelect: const <_Note>[
      _Note(_c5, 0.00, 0.22, gain: 0.7),
      _Note(_e5, 0.09, 0.30, gain: 0.7),
    ],
    SfxEvent.correct: const <_Note>[
      _Note(_c5, 0.00, 0.30, gain: 0.7),
      _Note(_e5, 0.10, 0.30, gain: 0.7),
      _Note(_g5, 0.20, 0.45, gain: 0.7),
    ],
    SfxEvent.incorrect: const <_Note>[
      _Note(392.0, 0.00, 0.26, gain: 0.6, attack: 0.02),
      _Note(311.13, 0.16, 0.40, gain: 0.6, attack: 0.02),
    ],
    SfxEvent.timeout: const <_Note>[
      _Note(_e5, 0.00, 0.16, gain: 0.55, attack: 0.012),
      _Note(_e5, 0.20, 0.22, gain: 0.45, attack: 0.012),
    ],
    SfxEvent.complete: const <_Note>[
      _Note(_c5, 0.00, 0.30, gain: 0.65),
      _Note(_e5, 0.12, 0.30, gain: 0.65),
      _Note(_g5, 0.24, 0.30, gain: 0.65),
      _Note(_c6, 0.36, 0.75, gain: 0.7),
    ],
  };

  static Duration durationOf(SfxEvent event) {
    final List<_Note> score = _scores[event]!;
    double end = 0;
    for (final _Note note in score) {
      end = math.max(end, note.start + note.length);
    }
    return Duration(microseconds: (end * 1e6).round());
  }

  static Float64List renderSamples(SfxEvent event) {
    final List<_Note> score = _scores[event]!;
    double end = 0;
    for (final _Note note in score) {
      end = math.max(end, note.start + note.length);
    }
    final Float64List samples = Float64List((end * sampleRate).ceil() + 1);
    for (final _Note note in score) {
      final int first = (note.start * sampleRate).round();
      final int count = (note.length * sampleRate).round();
      double phase = 0;
      for (int i = 0; i < count && first + i < samples.length; i++) {
        final double t = i / sampleRate;
        final double progress = i / count;
        final double frequency = note.glideTo == null
            ? note.frequency
            : note.frequency + (note.glideTo! - note.frequency) * progress;
        phase += 2 * math.pi * frequency / sampleRate;
        final double attack = note.attack <= 0 ? 1.0 : math.min(1.0, t / note.attack);
        final double release = math.min(1.0, (note.length - t) / 0.04);
        final double decay = math.exp(-3.2 * progress);
        final double envelope = attack * release * decay;
        final double tone = math.sin(phase) + 0.22 * math.sin(2 * phase);
        samples[first + i] += tone * envelope * note.gain;
      }
    }
    double highest = 0;
    for (final double s in samples) {
      highest = math.max(highest, s.abs());
    }
    if (highest > 0) {
      final double scale = peak / highest;
      for (int i = 0; i < samples.length; i++) {
        samples[i] *= scale;
      }
    }
    return samples;
  }

  static Uint8List renderWav(SfxEvent event) {
    final Float64List samples = renderSamples(event);
    final int dataBytes = samples.length * 2;
    final ByteData out = ByteData(44 + dataBytes);
    void tag(int offset, String text) {
      for (int i = 0; i < text.length; i++) {
        out.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    out.setUint32(4, 36 + dataBytes, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    out.setUint32(16, 16, Endian.little);
    out.setUint16(20, 1, Endian.little);
    out.setUint16(22, 1, Endian.little);
    out.setUint32(24, sampleRate, Endian.little);
    out.setUint32(28, sampleRate * 2, Endian.little);
    out.setUint16(32, 2, Endian.little);
    out.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    out.setUint32(40, dataBytes, Endian.little);
    for (int i = 0; i < samples.length; i++) {
      out.setInt16(44 + i * 2, (samples[i] * 32767).round().clamp(-32768, 32767), Endian.little);
    }
    return out.buffer.asUint8List();
  }
}
