import 'package:app/core/asset_catalog.dart';
import 'package:app/core/data_validation.dart';
import 'package:app/features/materials/data/materials_repository.dart';
import 'package:app/features/materials/domain/material_models.dart';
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
      expect(manifest.items, isEmpty);
      expect(manifest.kind, MaterialKind.ppt);
    });

    test('memetakan materi, jumlah halaman, rasio bawaan, dan thumbnail', () {
      final MaterialManifest ppt = MaterialManifestParser.parse(
        materialManifestJson(items: <Map<String, Object?>>[materialItem(pages: 4)]),
        MaterialKind.ppt,
        assetExists: _always,
      );
      expect(ppt.items.single.pageCount, 4);
      expect(ppt.items.single.aspectRatio, closeTo(16 / 9, 1e-12));
      expect(ppt.items.single.thumbnailAsset, ppt.items.single.pages.first);

      final MaterialManifest lkpd = MaterialManifestParser.parse(
        materialManifestJson(
          type: 'lkpd',
          items: <Map<String, Object?>>[
            materialItem(
              id: 'lkpd-1',
              folder: 'assets/materials/lkpd/lkpd-1',
              pages: 2,
              aspectRatio: 0.7,
            ),
          ],
        ),
        MaterialKind.lkpd,
        assetExists: _always,
      );
      expect(lkpd.items.single.aspectRatio, 0.7);
      expect(MaterialKind.lkpd.defaultAspectRatio, closeTo(3 / 4, 1e-12));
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
              materialManifestJson(type: 'lkpd'),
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
      expect(first.items.single.pageCount, 2);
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
      await expectLater(repository.load(MaterialKind.lkpd), throwsA(anything));
      bundle.put('assets/materials/lkpd/manifest.json', materialManifestJson(type: 'lkpd'));
      final MaterialManifest manifest = await repository.load(MaterialKind.lkpd);
      expect(manifest.items, isEmpty);
    });
  });
}
