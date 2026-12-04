import 'package:flutter_soloud/flutter_soloud.dart';

import '../../features/virtual_lab/engine/audio_engine.dart';

class SoLoudHost {
  SoLoudHost({SoLoud? soloud, Future<void> Function()? onInit, void Function()? onDeinit})
    : _onInit = onInit ?? _defaultInit(soloud ?? SoLoud.instance),
      _onDeinit = onDeinit ?? _defaultDeinit(soloud ?? SoLoud.instance);

  static final SoLoudHost shared = SoLoudHost();

  final Future<void> Function() _onInit;
  final void Function() _onDeinit;
  int _references = 0;
  Future<void>? _initialization;
  bool _ready = false;

  int get references => _references;

  bool get isReady => _ready;

  Future<void> acquire() async {
    _references++;
    try {
      await (_initialization ??= _initialize());
    } catch (_) {
      _references--;
      _initialization = null;
      rethrow;
    }
  }

  void release() {
    if (_references == 0) return;
    _references--;
    if (_references == 0 && _ready) {
      _ready = false;
      _initialization = null;
      _onDeinit();
    }
  }

  Future<void> _initialize() async {
    await _onInit();
    _ready = true;
  }

  static Future<void> Function() _defaultInit(SoLoud soloud) => () async {
    await soloud.init();
    soloud.setGlobalVolume(AudioLimits.masterVolume);
  };

  static void Function() _defaultDeinit(SoLoud soloud) => soloud.deinit;
}
