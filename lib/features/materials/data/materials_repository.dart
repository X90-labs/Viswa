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
      kind == MaterialKind.ppt ? AppAssets.pptManifest : AppAssets.lkmManifest;

  Future<MaterialManifest> load(MaterialKind kind, {bool refresh = false}) async {
    if (!refresh) {
      final MaterialManifest? cached = _cache[kind];
      if (cached != null) return cached;
    }
    final Set<String> assets = await _catalog.assets();
    final MaterialManifest primary = await _read(manifestPath(kind), kind, assets);
    if (kind != MaterialKind.lkm || !assets.contains(AppAssets.legacyLkpdManifest)) {
      return _cache[kind] = primary;
    }
    final MaterialManifest legacy = await _read(AppAssets.legacyLkpdManifest, kind, assets);
    final Set<String> known = <String>{for (final MaterialEntry entry in primary.entries) entry.id};
    final MaterialManifest merged = MaterialManifest(
      kind: kind,
      entries: List<MaterialEntry>.unmodifiable(<MaterialEntry>[
        ...primary.entries,
        ...legacy.entries.where((MaterialEntry entry) => !known.contains(entry.id)),
      ]),
    );
    return _cache[kind] = merged;
  }

  Future<MaterialManifest> _read(String path, MaterialKind kind, Set<String> assets) async {
    final String source = await _bundle.loadString(path, cache: false);
    return MaterialManifestParser.parse(
      source,
      kind,
      assetExists: assets.contains,
      sourceName: path,
    );
  }

  void clear() => _cache.clear();
}
