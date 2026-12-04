import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../../../core/audio/soloud_host.dart';
import 'audio_engine.dart';

class _Voice {
  _Voice(this.source, this.handle);

  final AudioSource source;
  final SoundHandle handle;
}

class SoLoudAudioEngine implements AudioEngine {
  SoLoudAudioEngine({SoLoud? soloud, SoLoudHost? host})
    : _soloud = soloud ?? SoLoud.instance,
      _host = host ?? SoLoudHost.shared;

  final SoLoud _soloud;
  final SoLoudHost _host;
  final List<_Voice> _voices = <_Voice>[];
  bool _ready = false;

  @override
  bool get isPlaying => _voices.isNotEmpty;

  @override
  Future<AudioAvailability> initialize() async {
    if (_ready) return const AudioAvailability.supported();
    try {
      await _host.acquire();
      _ready = true;
      return const AudioAvailability.supported();
    } catch (error) {
      debugPrint('SoLoud init gagal: $error');
      return AudioAvailability.unsupported('$error');
    }
  }

  @override
  Future<void> start(List<ToneSpec> tones) async {
    if (!_ready) {
      throw StateError('Mesin audio belum diinisialisasi.');
    }
    await stop();
    for (final ToneSpec tone in tones) {
      final AudioSource source = await _soloud.loadWaveform(WaveForm.sin, false, 1, 0);
      _soloud.setWaveformFreq(source, AudioLimits.clampFrequency(tone.frequency));
      final SoundHandle handle = _soloud.play(source, volume: 0);
      _soloud.fadeVolume(handle, _safeGain(tone.gain), AudioLimits.fade);
      _voices.add(_Voice(source, handle));
    }
  }

  @override
  void update(List<ToneSpec> tones) {
    if (!_ready || _voices.length != tones.length) return;
    for (int i = 0; i < tones.length; i++) {
      final _Voice voice = _voices[i];
      _soloud.setWaveformFreq(voice.source, AudioLimits.clampFrequency(tones[i].frequency));
      _soloud.setVolume(voice.handle, _safeGain(tones[i].gain));
    }
  }

  @override
  Future<void> stop() async {
    if (!_ready || _voices.isEmpty) return;
    final List<_Voice> ending = List<_Voice>.of(_voices);
    _voices.clear();
    for (final _Voice voice in ending) {
      try {
        _soloud.fadeVolume(voice.handle, 0, AudioLimits.fade);
      } catch (error) {
        debugPrint('SoLoud fade gagal: $error');
      }
    }
    await Future<void>.delayed(AudioLimits.fade);
    for (final _Voice voice in ending) {
      try {
        await _soloud.stop(voice.handle);
        await _soloud.disposeSource(voice.source);
      } catch (error) {
        debugPrint('SoLoud stop gagal: $error');
      }
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    if (_ready) {
      _ready = false;
      _host.release();
    }
  }

  double _safeGain(double gain) => gain.isNaN ? 0 : gain.clamp(0, 1).toDouble();
}
