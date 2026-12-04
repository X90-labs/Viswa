import 'package:app/core/asset_catalog.dart';
import 'package:app/core/data_validation.dart';
import 'package:app/features/materials/data/materials_repository.dart';
import 'package:app/features/materials/domain/material_models.dart';
import 'package:app/features/role/domain/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_asset_bundle.dart';

bool _always(String path) => true;

DataValidationException _failure(void Function() body) {
  try {
    body();
  } on DataValidationException catch (error) {
    return error;
  }
  fail('seharusnya melempar DataValidationException');
}

String _issues(DataValidationException error) => error.issues.map((DataIssue i) => '$i').join('\n');

Map<String, Object> _pages(String folder, int count) => <String, Object>{
  for (int i = 1; i <= count; i++) '$folder/slide-${i.toString().padLeft(3, '0')}.png': kTinyPng,
};

void main() {
  group('MaterialManifestParser', () {
    test('manifest kosong valid dan menghasilkan daftar kosong', () {
      final MaterialManifest manifest = MaterialManifestParser.parse(
        materialManifestJson(),
        MaterialKind.ppt,
        assetExists: _always,
      );
      expect(manifest.entries, isEmpty);
      expect(manifest.kind, MaterialKind.ppt);
    });

    test('memetakan materi, jumlah halaman, rasio bawaan, dan thumbnail', () {
      final MaterialManifest ppt = MaterialManifestParser.parse(
        materialManifestJson(items: <Map<String, Object?>>[materialItem(pages: 4)]),
        MaterialKind.ppt,
        assetExists: _always,
      );
      final MaterialItem slides = ppt.entries.single.variantFor(UserRole.student)!;
      expect(slides.pageCount, 4);
      expect(slides.aspectRatio, closeTo(16 / 9, 1e-12));
      expect(slides.thumbnailAsset, slides.pages.first);
      expect(ppt.entries.single.roleSpecific, isFalse);
      expect(identical(ppt.entries.single.variantFor(UserRole.teacher), slides), isTrue);

      final MaterialManifest lkm = MaterialManifestParser.parse(
        lkmManifestJson(items: <Map<String, Object?>>[lkmItem(id: 'lkm-1', aspectRatio: 0.7)]),
        MaterialKind.lkm,
        assetExists: _always,
      );
      expect(lkm.entries.single.variantFor(UserRole.student)!.aspectRatio, 0.7);
      expect(MaterialKind.lkm.defaultAspectRatio, closeTo(3 / 4, 1e-12));
    });

    test('JSON rusak, skema salah, dan jenis tidak sesuai', () {
      expect(
        _issues(
          _failure(
            () => MaterialManifestParser.parse('{x', MaterialKind.ppt, assetExists: _always),
          ),
        ),
        contains('JSON tidak valid'),
      );
      expect(
        _issues(
          _failure(
            () => MaterialManifestParser.parse(
              materialManifestJson(schemaVersion: 9),
              MaterialKind.ppt,
              assetExists: _always,
            ),
          ),
        ),
        contains('schemaVersion'),
      );
      expect(
        _issues(
          _failure(
            () => MaterialManifestParser.parse(
              materialManifestJson(type: 'lkm'),
              MaterialKind.ppt,
              assetExists: _always,
            ),
          ),
        ),
        contains('type'),
      );
    });

    test('aset halaman yang hilang dilaporkan per halaman', () {
      final DataValidationException error = _failure(
        () => MaterialManifestParser.parse(
          materialManifestJson(items: <Map<String, Object?>>[materialItem(pages: 3)]),
          MaterialKind.ppt,
          assetExists: (String path) => !path.endsWith('002.png'),
        ),
      );
      expect(_issues(error), contains('items[0].pages[1]'));
      expect(_issues(error), contains('slide-002.png'));
    });

    test('id ganda, halaman kosong, pageCount, dan rasio tidak valid', () {
      final DataValidationException error = _failure(
        () => MaterialManifestParser.parse(
          materialManifestJson(
            items: <Map<String, Object?>>[
              materialItem(id: 'a'),
              materialItem(id: 'a', pageCount: 99),
              <String, Object?>{'id': 'c', 'title': 'C', 'pages': <String>[]},
              materialItem(id: 'd', aspectRatio: -1),
            ],
          ),
          MaterialKind.ppt,
          assetExists: _always,
        ),
      );
      final String text = _issues(error);
      expect(text, contains('id "a" sudah dipakai'));
      expect(text, contains('items[1].pageCount'));
      expect(text, contains('items[2].pages'));
      expect(text, contains('items[3].aspectRatio'));
    });
  });

  group('MaterialsRepository', () {
    test('memuat manifest dari bundle, memvalidasi aset, dan men-cache hasil', () async {
      final MemoryAssetBundle bundle = MemoryAssetBundle(<String, Object>{
        'assets/materials/ppt/manifest.json': materialManifestJson(
          items: <Map<String, Object?>>[materialItem(pages: 2)],
        ),
        ..._pages('assets/materials/ppt/gelombang', 2),
      });
      final MaterialsRepository repository = MaterialsRepository(bundle, AssetCatalog(bundle));
      final MaterialManifest first = await repository.load(MaterialKind.ppt);
      expect(first.entries.single.variantFor(UserRole.student)!.pageCount, 2);
      expect(identical(await repository.load(MaterialKind.ppt), first), isTrue);
      expect(identical(await repository.load(MaterialKind.ppt, refresh: true), first), isFalse);
    });

    test('halaman yang tidak ada di bundle membuat manifest ditolak dengan detail', () async {
      final MemoryAssetBundle bundle = MemoryAssetBundle(<String, Object>{
        'assets/materials/ppt/manifest.json': materialManifestJson(
          items: <Map<String, Object?>>[materialItem(pages: 2)],
        ),
      });
      final MaterialsRepository repository = MaterialsRepository(bundle, AssetCatalog(bundle));
      await expectLater(
        repository.load(MaterialKind.ppt),
        throwsA(
          isA<DataValidationException>().having(
            (DataValidationException e) => e.detail,
            'detail',
            contains('aset tidak ditemukan'),
          ),
        ),
      );
    });

    test('kegagalan tidak di-cache sehingga Coba Lagi berhasil setelah berkas tersedia', () async {
      final MemoryAssetBundle bundle = MemoryAssetBundle(<String, Object>{});
      final MaterialsRepository repository = MaterialsRepository(bundle, AssetCatalog(bundle));
      await expectLater(repository.load(MaterialKind.lkm), throwsA(anything));
      bundle.put('assets/materials/lkm/manifest.json', lkmManifestJson());
      final MaterialManifest manifest = await repository.load(MaterialKind.lkm);
      expect(manifest.entries, isEmpty);
    });
  });

  group('LKM skema 2: varian murid dan guru', () {
    MaterialManifest parse(String json) =>
        MaterialManifestParser.parse(json, MaterialKind.lkm, assetExists: _always);

    test('memetakan varian murid dan guru dengan halaman masing-masing', () {
      final MaterialManifest manifest = parse(
        lkmManifestJson(items: <Map<String, Object?>>[lkmItem(student: 2, teacher: 5)]),
      );
      final MaterialEntry entry = manifest.entries.single;
      expect(entry.roleSpecific, isTrue);
      expect(entry.variantFor(UserRole.student)!.pageCount, 2);
      expect(entry.variantFor(UserRole.teacher)!.pageCount, 5);
      expect(
        entry.variantFor(UserRole.teacher)!.pages.every((String p) => p.contains('/teacher/')),
        isTrue,
      );
      expect(
        entry.variantFor(UserRole.student)!.pages.every((String p) => p.contains('/student/')),
        isTrue,
      );
    });

    test('varian guru yang belum ada tidak pernah digantikan varian murid', () {
      final MaterialEntry entry = parse(
        lkmManifestJson(items: <Map<String, Object?>>[lkmItem(teacher: 0)]),
      ).entries.single;
      expect(entry.hasVariantFor(UserRole.student), isTrue);
      expect(entry.hasVariantFor(UserRole.teacher), isFalse);
      expect(entry.variantFor(UserRole.teacher), isNull);
    });

    test('varian murid yang belum ada tidak digantikan varian guru', () {
      final MaterialEntry entry = parse(
        lkmManifestJson(items: <Map<String, Object?>>[lkmItem(student: 0)]),
      ).entries.single;
      expect(entry.variantFor(UserRole.student), isNull);
      expect(entry.variantFor(UserRole.teacher), isNotNull);
    });

    test('tanpa varian sama sekali ditolak', () {
      final DataValidationException error = _failure(
        () =>
            parse(lkmManifestJson(items: <Map<String, Object?>>[lkmItem(student: 0, teacher: 0)])),
      );
      expect(_issues(error), contains('items[0].variants'));
    });

    test('kunci varian tidak dikenal, pages di tingkat item, dan halaman hilang dilaporkan', () {
      final Map<String, Object?> unknown = lkmItem(id: 'a');
      (unknown['variants']! as Map<String, Object?>)['dosen'] = <String, Object?>{
        'pages': <String>['x.png'],
      };
      final Map<String, Object?> flat = lkmItem(id: 'b')..['pages'] = <String>['y.png'];
      final DataValidationException error = _failure(
        () => MaterialManifestParser.parse(
          lkmManifestJson(
            items: <Map<String, Object?>>[
              unknown,
              flat,
              lkmItem(id: 'c'),
            ],
          ),
          MaterialKind.lkm,
          assetExists: (String path) => !path.contains('/c/teacher/page-002'),
        ),
      );
      final String text = _issues(error);
      expect(text, contains('items[0].variants.dosen'));
      expect(text, contains('items[1].pages'));
      expect(text, contains('items[2].variants.teacher.pages[1]'));
    });

    test('pageCount varian harus sama dengan jumlah halaman', () {
      final Map<String, Object?> item = lkmItem();
      ((item['variants']! as Map<String, Object?>)['teacher']!
              as Map<String, Object?>)['pageCount'] =
          99;
      final DataValidationException error = _failure(
        () => parse(lkmManifestJson(items: <Map<String, Object?>>[item])),
      );
      expect(_issues(error), contains('items[0].variants.teacher.pageCount'));
    });

    test('skema 2 mewajibkan type lkm', () {
      final DataValidationException error = _failure(
        () => parse('{"schemaVersion":2,"type":"lkpd","items":[]}'),
      );
      expect(_issues(error), contains('type'));
    });
  });

  group('LKM kompatibilitas manifest lkpd skema 1', () {
    test('LKPD lama dibaca sebagai varian murid saja', () {
      final MaterialManifest manifest = MaterialManifestParser.parse(
        materialManifestJson(
          type: 'lkpd',
          items: <Map<String, Object?>>[
            materialItem(id: 'lama', folder: 'assets/materials/lkpd/lama', pages: 2),
          ],
        ),
        MaterialKind.lkm,
        assetExists: _always,
      );
      final MaterialEntry entry = manifest.entries.single;
      expect(entry.variantFor(UserRole.student)!.pageCount, 2);
      expect(entry.variantFor(UserRole.teacher), isNull);
      expect(entry.roleSpecific, isTrue);
    });

    test('repositori menggabungkan manifest lkm dan lkpd; id kanonik menang', () async {
      final MemoryAssetBundle bundle = MemoryAssetBundle(<String, Object>{
        'assets/materials/lkm/manifest.json': lkmManifestJson(
          items: <Map<String, Object?>>[lkmItem(id: 'baru')],
        ),
        ...lkmPages(id: 'baru'),
        'assets/materials/lkpd/manifest.json': materialManifestJson(
          type: 'lkpd',
          items: <Map<String, Object?>>[
            materialItem(id: 'lama', folder: 'assets/materials/lkpd/lama', pages: 1),
            materialItem(id: 'baru', folder: 'assets/materials/lkpd/baru', pages: 1),
          ],
        ),
        ..._pages('assets/materials/lkpd/lama', 1),
        ..._pages('assets/materials/lkpd/baru', 1),
      });
      final MaterialManifest manifest = await MaterialsRepository(
        bundle,
        AssetCatalog(bundle),
      ).load(MaterialKind.lkm);
      expect(manifest.entries.map((MaterialEntry e) => e.id), <String>['baru', 'lama']);
      expect(
        manifest.entries.first.variantFor(UserRole.teacher),
        isNotNull,
        reason: 'entri kanonik tidak ditimpa LKPD lama',
      );
      expect(manifest.entries.last.variantFor(UserRole.teacher), isNull);
    });

    test('hanya manifest lkpd lama tanpa lkm tetap gagal terkendali', () async {
      final MemoryAssetBundle bundle = MemoryAssetBundle(<String, Object>{
        'assets/materials/lkpd/manifest.json': materialManifestJson(type: 'lkpd'),
      });
      await expectLater(
        MaterialsRepository(bundle, AssetCatalog(bundle)).load(MaterialKind.lkm),
        throwsA(anything),
      );
    });
  });
}
