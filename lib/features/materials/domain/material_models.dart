import 'dart:convert';

import '../../../core/data_validation.dart';
import '../../role/domain/user_role.dart';

enum MaterialKind {
  ppt('ppt', 'PPT', 'slide', 16 / 9),
  lkm('lkm', 'LKM', 'halaman', 3 / 4);

  const MaterialKind(this.wire, this.label, this.pageNoun, this.defaultAspectRatio);

  final String wire;
  final String label;
  final String pageNoun;
  final double defaultAspectRatio;

  String get pageNounCapitalized => '${pageNoun[0].toUpperCase()}${pageNoun.substring(1)}';

  bool get isRoleSpecific => this == MaterialKind.lkm;

  Set<String> get acceptedTypes =>
      this == MaterialKind.lkm ? const <String>{'lkm', 'lkpd'} : <String>{wire};

  Set<int> get acceptedSchemas => this == MaterialKind.lkm ? const <int>{1, 2} : const <int>{1};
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

class MaterialEntry {
  const MaterialEntry({
    required this.id,
    required this.title,
    required this.description,
    required this.variants,
    required this.roleSpecific,
  });

  final String id;
  final String title;
  final String description;
  final Map<UserRole, MaterialItem> variants;
  final bool roleSpecific;

  MaterialItem? variantFor(UserRole role) => variants[role];

  bool hasVariantFor(UserRole role) => variants.containsKey(role);

  MaterialItem get preview => variants[UserRole.student] ?? variants.values.first;
}

class MaterialManifest {
  const MaterialManifest({required this.kind, required this.entries});

  final MaterialKind kind;
  final List<MaterialEntry> entries;

  bool get isEmpty => entries.isEmpty;
}

abstract final class MaterialManifestParser {
  static const int supportedSchema = 2;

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

    final Object? schema = root['schemaVersion'];
    if (schema is! int || !kind.acceptedSchemas.contains(schema)) {
      issues.add(
        'schemaVersion',
        'harus salah satu dari ${kind.acceptedSchemas.join(', ')}, ditemukan $schema',
      );
    }
    final Object? type = root['type'];
    if (type is! String || !kind.acceptedTypes.contains(type)) {
      issues.add(
        'type',
        'harus ${kind.acceptedTypes.map((String t) => '"$t"').join(' atau ')}, ditemukan $type',
      );
    } else if (schema == 2 && type != kind.wire) {
      issues.add('type', 'skema 2 mewajibkan "${kind.wire}", ditemukan "$type"');
    }
    final Object? rawItems = root['items'];
    if (rawItems is! List<Object?>) {
      issues.add('items', 'wajib berupa daftar');
      issues.fail();
    }

    final bool variantSchema = kind.isRoleSpecific && schema == 2;
    final List<MaterialEntry> entries = <MaterialEntry>[];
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
      final String description = rawDescription is String ? rawDescription : '';

      final Map<UserRole, MaterialItem> variants = <UserRole, MaterialItem>{};
      if (variantSchema) {
        _parseVariants(raw, where, id, title, description, kind, assetExists, issues, variants);
      } else {
        final MaterialItem? item = _parseVariant(
          raw,
          where,
          id,
          title,
          description,
          kind,
          assetExists,
          issues,
        );
        if (item != null) {
          if (kind.isRoleSpecific) {
            variants[UserRole.student] = item;
          } else {
            variants[UserRole.student] = item;
            variants[UserRole.teacher] = item;
          }
        }
      }

      if (id != null && title != null && variants.isNotEmpty) {
        entries.add(
          MaterialEntry(
            id: id,
            title: title,
            description: description,
            variants: Map<UserRole, MaterialItem>.unmodifiable(variants),
            roleSpecific: kind.isRoleSpecific,
          ),
        );
      }
    }

    issues.throwIfAny();
    return MaterialManifest(kind: kind, entries: List<MaterialEntry>.unmodifiable(entries));
  }

  static void _parseVariants(
    Map<String, Object?> raw,
    String where,
    String? id,
    String? title,
    String description,
    MaterialKind kind,
    AssetExists assetExists,
    IssueCollector issues,
    Map<UserRole, MaterialItem> out,
  ) {
    if (raw.containsKey('pages')) {
      issues.add(
        '$where.pages',
        'skema 2 memakai variants.student / variants.teacher, bukan pages',
      );
    }
    final Object? rawVariants = raw['variants'];
    if (rawVariants is! Map<String, Object?> || rawVariants.isEmpty) {
      issues.add(
        '$where.variants',
        'wajib berupa objek dengan minimal satu varian (student atau teacher)',
      );
      return;
    }
    for (final MapEntry<String, Object?> entry in rawVariants.entries) {
      final UserRole? role = _roleFromWire(entry.key);
      final String variantWhere = '$where.variants.${entry.key}';
      if (role == null) {
        issues.add(variantWhere, 'varian tidak dikenal; gunakan student atau teacher');
        continue;
      }
      final Object? value = entry.value;
      if (value is! Map<String, Object?>) {
        issues.add(variantWhere, 'harus berupa objek');
        continue;
      }
      final Map<String, Object?> merged = <String, Object?>{
        if (raw['aspectRatio'] != null) 'aspectRatio': raw['aspectRatio'],
        if (raw['thumbnail'] != null) 'thumbnail': raw['thumbnail'],
        ...value,
      };
      final MaterialItem? item = _parseVariant(
        merged,
        variantWhere,
        id,
        title,
        description,
        kind,
        assetExists,
        issues,
      );
      if (item != null) out[role] = item;
    }
  }

  static UserRole? _roleFromWire(String wire) {
    for (final UserRole role in UserRole.values) {
      if (role.wire == wire) return role;
    }
    return null;
  }

  static MaterialItem? _parseVariant(
    Map<String, Object?> raw,
    String where,
    String? id,
    String? title,
    String description,
    MaterialKind kind,
    AssetExists assetExists,
    IssueCollector issues,
  ) {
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

    if (id == null ||
        title == null ||
        pages.isEmpty ||
        pages.length != (rawPages as List<Object?>).length) {
      return null;
    }
    return MaterialItem(
      id: id,
      title: title,
      description: description,
      pages: List<String>.unmodifiable(pages),
      aspectRatio: ratio,
      thumbnail: thumbnail,
    );
  }
}
