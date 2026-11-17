import 'package:flutter/services.dart';

import '../../../core/asset_catalog.dart';
import '../../../core/assets.dart';
import '../domain/material_models.dart';

class MaterialsRepository {
  MaterialsRepository(this._bundle, this._catalog);

  final AssetBundle _bundle;
  final AssetCatalog _catalog;
  final Map<MaterialKind, MaterialManifest> _cache = <MaterialKind, MaterialManifest>{};

  static String manifestPath(MaterialKind kind) =>
      kind == MaterialKind.ppt ? AppAssets.pptManifest : AppAssets.lkpdManifest;

  Future<MaterialManifest> load(MaterialKind kind, {bool refresh = false}) async {
    if (!refresh) {
      final MaterialManifest? cached = _cache[kind];
      if (cached != null) return cached;
    }
    final String path = manifestPath(kind);
    final String source = await _bundle.loadString(path, cache: false);
    final Set<String> assets = await _catalog.assets();
    final MaterialManifest manifest = MaterialManifestParser.parse(
      source,
      kind,
      assetExists: assets.contains,
      sourceName: path,
    );
    _cache[kind] = manifest;
    return manifest;
  }

  void clear() => _cache.clear();
}
