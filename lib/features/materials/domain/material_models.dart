import 'dart:convert';

import '../../../core/data_validation.dart';

enum MaterialKind {
  ppt('ppt', 'PPT', 'slide', 16 / 9),
  lkpd('lkpd', 'LKPD', 'halaman', 3 / 4);

  const MaterialKind(this.wire, this.label, this.pageNoun, this.defaultAspectRatio);

  final String wire;
  final String label;
  final String pageNoun;
  final double defaultAspectRatio;

  String get pageNounCapitalized => '${pageNoun[0].toUpperCase()}${pageNoun.substring(1)}';
}

class MaterialItem {
  const MaterialItem({
    required this.id,
    required this.title,
    required this.description,
    required this.pages,
    required this.aspectRatio,
    this.thumbnail,
  });

  final String id;
  final String title;
  final String description;
  final List<String> pages;
  final double aspectRatio;
  final String? thumbnail;

  int get pageCount => pages.length;

  String get thumbnailAsset => thumbnail ?? pages.first;
}

class MaterialManifest {
  const MaterialManifest({required this.kind, required this.items});

  final MaterialKind kind;
  final List<MaterialItem> items;
}

abstract final class MaterialManifestParser {
  static const int supportedSchema = 1;

  static MaterialManifest parse(
    String source,
    MaterialKind kind, {
    required AssetExists assetExists,
    String sourceName = 'manifest materi',
  }) {
    final IssueCollector issues = IssueCollector(sourceName);

    Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      issues.add('berkas', 'JSON tidak valid (${error.message})');
      issues.fail();
    }
    if (decoded is! Map<String, Object?>) {
      issues.add('berkas', 'akar JSON harus berupa objek');
      issues.fail();
    }
    final Map<String, Object?> root = decoded;

    if (root['schemaVersion'] != supportedSchema) {
      issues.add(
        'schemaVersion',
        'harus bernilai $supportedSchema, ditemukan ${root['schemaVersion']}',
      );
    }
    if (root['type'] != kind.wire) {
      issues.add('type', 'harus "${kind.wire}", ditemukan ${root['type']}');
    }
    final Object? rawItems = root['items'];
    if (rawItems is! List<Object?>) {
      issues.add('items', 'wajib berupa daftar');
      issues.fail();
    }

    final List<MaterialItem> items = <MaterialItem>[];
    final Set<String> ids = <String>{};
    for (int i = 0; i < rawItems.length; i++) {
      final String where = 'items[$i]';
      final Object? raw = rawItems[i];
      if (raw is! Map<String, Object?>) {
        issues.add(where, 'harus berupa objek');
        continue;
      }
      final String? id = issues.requireString(raw, 'id', where);
      if (id != null && !ids.add(id)) issues.add('$where.id', 'id "$id" sudah dipakai');
      final String? title = issues.requireString(raw, 'title', where);

      final Object? rawDescription = raw['description'];
      if (rawDescription != null && rawDescription is! String) {
        issues.add('$where.description', 'harus berupa teks');
      }

      final Object? rawPages = raw['pages'];
      final List<String> pages = <String>[];
      if (rawPages is! List<Object?> || rawPages.isEmpty) {
        issues.add('$where.pages', 'wajib berupa daftar dengan minimal satu halaman');
      } else {
        for (int p = 0; p < rawPages.length; p++) {
          final Object? page = rawPages[p];
          if (page is! String || page.isEmpty) {
            issues.add('$where.pages[$p]', 'harus berupa jalur aset');
          } else if (!assetExists(page)) {
            issues.add('$where.pages[$p]', 'aset tidak ditemukan: $page');
          } else {
            pages.add(page);
          }
        }
        final Object? declared = raw['pageCount'];
        if (declared != null && declared != rawPages.length) {
          issues.add(
            '$where.pageCount',
            'dinyatakan $declared tetapi daftar berisi ${rawPages.length}',
          );
        }
      }

      final Object? rawRatio = raw['aspectRatio'];
      double ratio = kind.defaultAspectRatio;
      if (rawRatio != null) {
        if (rawRatio is num && rawRatio > 0) {
          ratio = rawRatio.toDouble();
        } else {
          issues.add('$where.aspectRatio', 'harus bilangan positif');
        }
      }

      final Object? rawThumb = raw['thumbnail'];
      String? thumbnail;
      if (rawThumb != null) {
        if (rawThumb is String && assetExists(rawThumb)) {
          thumbnail = rawThumb;
        } else {
          issues.add('$where.thumbnail', 'aset tidak ditemukan: $rawThumb');
        }
      }

      if (id != null && title != null && pages.isNotEmpty) {
        items.add(
          MaterialItem(
            id: id,
            title: title,
            description: rawDescription is String ? rawDescription : '',
            pages: List<String>.unmodifiable(pages),
            aspectRatio: ratio,
            thumbnail: thumbnail,
          ),
        );
      }
    }

    issues.throwIfAny();
    return MaterialManifest(kind: kind, items: List<MaterialItem>.unmodifiable(items));
  }
}
