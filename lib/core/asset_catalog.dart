import 'package:flutter/services.dart';

class AssetCatalog {
  AssetCatalog(this._bundle);

  final AssetBundle _bundle;
  Future<Set<String>>? _assets;

  Future<Set<String>> assets() {
    final Future<Set<String>>? cached = _assets;
    if (cached != null) return cached;
    final Future<Set<String>> pending = AssetManifest.loadFromAssetBundle(
      _bundle,
    ).then((AssetManifest manifest) => manifest.listAssets().toSet());
    _assets = pending;
    pending.then<void>(
      (Set<String> _) {},
      onError: (Object _) {
        if (identical(_assets, pending)) _assets = null;
      },
    );
    return pending;
  }

  void invalidate() => _assets = null;

  Future<bool> contains(String path) async => (await assets()).contains(path);
}
