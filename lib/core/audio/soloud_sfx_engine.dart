import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'sfx.dart';
import 'sfx_synth.dart';
import 'soloud_host.dart';

class SoLoudSfxEngine implements SfxEngine {
  SoLoudSfxEngine({SoLoud? soloud, SoLoudHost? host})
    : _soloud = soloud ?? SoLoud.instance,
      _host = host ?? SoLoudHost.shared;

  final SoLoud _soloud;
  final SoLoudHost _host;
  final Map<SfxEvent, AudioSource> _sources = <SfxEvent, AudioSource>{};
  SoundHandle? _current;
  bool _acquired = false;

  @override
  Future<bool> initialize() async {
    if (_acquired) return true;
    try {
      await _host.acquire();
      _acquired = true;
      for (final SfxEvent event in SfxEvent.values) {
        _sources[event] = await _soloud.loadMem(
          'viswa-sfx-${event.name}.wav',
          SfxSynth.renderWav(event),
        );
      }
      return true;
    } catch (error) {
      debugPrint('SoLoud efek suara gagal: $error');
      await dispose();
      return false;
    }
  }

  @override
  Future<void> play(SfxEvent event, {required double volume}) async {
    final AudioSource? source = _sources[event];
    if (!_acquired || source == null) return;
    await stop();
    _current = _soloud.play(source, volume: volume.clamp(0.0, 1.0).toDouble());
  }

  @override
  Future<void> stop() async {
    final SoundHandle? handle = _current;
    _current = null;
    if (handle == null || !_acquired) return;
    try {
      if (_soloud.getIsValidVoiceHandle(handle)) await _soloud.stop(handle);
    } catch (error) {
      debugPrint('Menghentikan efek suara gagal: $error');
    }
  }

  @override
  Future<void> dispose() async {
    if (!_acquired) return;
    await stop();
    for (final AudioSource source in _sources.values) {
      try {
        await _soloud.disposeSource(source);
      } catch (error) {
        debugPrint('Membuang sumber efek suara gagal: $error');
      }
    }
    _sources.clear();
    _acquired = false;
    _host.release();
  }
}
