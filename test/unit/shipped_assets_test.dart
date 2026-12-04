import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/core/asset_catalog.dart';
import 'package:app/core/assets.dart';
import 'package:app/features/materials/data/materials_repository.dart';
import 'package:app/features/materials/domain/material_models.dart';
import 'package:app/features/question_bank/data/question_repository.dart';
import 'package:app/features/question_bank/domain/question_models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AssetCatalog catalog;

  setUp(() => catalog = AssetCatalog(rootBundle));

  group('bank soal yang dibundel', () {
    test('keempat bank terbuka dengan jumlah soal sesuai manifest', () async {
      final QuestionCatalog result = await QuestionRepository(rootBundle, catalog).load();
      final Map<String, int> counts = <String, int>{
        for (final BankEntryResult e in result.entries) e.entry.id: e.bank?.questions.length ?? -1,
      };
      expect(counts, <String, int>{
        'gelombang-bunyi': 8,
        'frekuensi-amplitudo': 10,
        'panjang-gelombang': 8,
        'interferensi-bunyi': 8,
      });
      expect(result.openableCount, 4);
      for (final BankEntryResult e in result.entries) {
        expect(e.issues, isEmpty, reason: e.detail);
      }
    });

    test('setiap soal punya 4 opsi unik, kunci valid, dan penjelasan', () async {
      final QuestionCatalog result = await QuestionRepository(rootBundle, catalog).load();
      final Set<String> ids = <String>{};
      final Map<String, int> keys = <String, int>{};
      for (final BankEntryResult e in result.entries) {
        for (final Question q in e.bank!.questions) {
          expect(ids.add(q.id), isTrue, reason: 'id soal ganda: ${q.id}');
          expect(q.options, hasLength(4), reason: q.id);
          expect(q.options.map((AnswerOption o) => o.id).toSet(), hasLength(4), reason: q.id);
          expect(
            q.options.map((AnswerOption o) => o.text.trim()).toSet(),
            hasLength(4),
            reason: q.id,
          );
          expect(
            q.options.any((AnswerOption o) => o.id == q.correctOptionId),
            isTrue,
            reason: q.id,
          );
          expect(q.text.trim(), isNotEmpty, reason: q.id);
          expect(q.explanation.trim().length, greaterThan(20), reason: q.id);
          keys.update(q.correctOptionId, (int n) => n + 1, ifAbsent: () => 1);
        }
      }
      expect(ids, hasLength(34));
      expect(keys.keys.toSet(), <String>{'a', 'b', 'c', 'd'});
      for (final int n in keys.values) {
        expect(n, inInclusiveRange(6, 11), reason: 'sebaran kunci jawaban $keys');
      }
    });

    test('tidak ada berkas bank yatim di assets/questions', () async {
      final Map<String, Object?> manifest =
          jsonDecode(await rootBundle.loadString(AppAssets.questionManifest))
              as Map<String, Object?>;
      final Set<String> listed = <String>{
        for (final Object? b in manifest['banks']! as List<Object?>)
          (b! as Map<String, Object?>)['file']! as String,
      };
      final Set<String> onDisk = <String>{
        for (final FileSystemEntity f in Directory('assets/questions').listSync())
          if (f.path.endsWith('.json') && !f.path.endsWith('manifest.json'))
            f.uri.pathSegments.last,
      };
      expect(onDisk, listed);
    });
  });

  group('materi PPT dan LKM yang dibundel', () {
    for (final MaterialKind kind in MaterialKind.values) {
      test('manifest ${kind.name} valid dan setiap halamannya ada di bundel', () async {
        final MaterialManifest manifest = await MaterialsRepository(rootBundle, catalog).load(kind);
        expect(manifest.kind, kind);
        final Set<String> assets = await catalog.assets();
        for (final MaterialEntry entry in manifest.entries) {
          expect(entry.variants, isNotEmpty);
          for (final MaterialItem item in entry.variants.values) {
            expect(item.pages, isNotEmpty);
            for (final String page in item.pages) {
              expect(assets, contains(page));
            }
          }
        }
        final Map<String, Object?> raw =
            jsonDecode(await rootBundle.loadString(MaterialsRepository.manifestPath(kind)))
                as Map<String, Object?>;
        expect(raw['schemaVersion'], kind == MaterialKind.lkm ? 2 : 1);
        expect(raw['type'], kind.wire);
      });
    }

    test('folder sumber materi tersedia untuk alur persiapan', () {
      expect(File('materials_src/ppt/.gitkeep').existsSync(), isTrue);
      expect(File('materials_src/lkm/student/.gitkeep').existsSync(), isTrue);
      expect(File('materials_src/lkm/teacher/.gitkeep').existsSync(), isTrue);
      expect(File('tool/prepare_materials.py').existsSync(), isTrue);
      expect(File('tool/validate_assets.dart').existsSync(), isTrue);
    });
  });

  group('logo dan font', () {
    Future<ui.Image> decode(String path) async {
      final ByteData data = await rootBundle.load(path);
      final ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return (await codec.getNextFrame()).image;
    }

    test('logo VISWA dan UNESA dibundel dalam varian 1x sampai 4x berukuran tampilan', () async {
      expect(AppAssets.logo, 'assets/brand/logo.png');
      expect(AppAssets.logoUnesa, 'assets/brand/logo-unesa.png');
      final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final (String name, double ratio, int height) in <(String, double, int)>[
        ('logo.png', 1491 / 1055, 112),
        ('logo-unesa.png', 1.0, 96),
      ]) {
        expect(manifest.listAssets(), contains('assets/brand/$name'));
        final Set<double?> ratios = <double?>{
          for (final AssetMetadata variant in manifest.getAssetVariants('assets/brand/$name')!)
            variant.targetDevicePixelRatio,
        };
        expect(ratios, containsAll(<double>[2, 3, 4]), reason: name);
        for (final int scale in <int>[1, 2, 3, 4]) {
          final String path = scale == 1 ? 'assets/brand/$name' : 'assets/brand/$scale.0x/$name';
          final ui.Image image = await decode(path);
          expect(image.height, height * scale, reason: path);
          expect(image.width / image.height, closeTo(ratio, 0.01), reason: path);
        }
      }
    });

    test(
      'avatar guru dan murid dibundel 1x sampai 4x, persegi, dan hampir seluruhnya buram',
      () async {
        expect(AppAssets.avatarTeacher, 'assets/brand/avatar-guru.png');
        expect(AppAssets.avatarStudent, 'assets/brand/avatar-murid.png');
        final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
        for (final String name in <String>['avatar-guru.png', 'avatar-murid.png']) {
          expect(manifest.listAssets(), contains('assets/brand/$name'));
          final Set<double?> ratios = <double?>{
            for (final AssetMetadata variant in manifest.getAssetVariants('assets/brand/$name')!)
              variant.targetDevicePixelRatio,
          };
          expect(ratios, containsAll(<double>[2, 3, 4]), reason: name);
          for (final int scale in <int>[1, 2, 3, 4]) {
            final String path = scale == 1 ? 'assets/brand/$name' : 'assets/brand/$scale.0x/$name';
            final ui.Image image = await decode(path);
            expect(image.width, 112 * scale, reason: path);
            expect(image.height, 112 * scale, reason: path);
            final ByteData bytes = (await image.toByteData())!;
            int visible = 0;
            int solid = 0;
            for (int i = 3; i < bytes.lengthInBytes; i += 4) {
              final int alpha = bytes.getUint8(i);
              if (alpha > 0) visible++;
              if (alpha == 255) solid++;
            }
            expect(
              solid / visible,
              greaterThan(0.8),
              reason: '$path tembus pandang di bagian dalam',
            );
            expect(bytes.getUint8(3), 0, reason: '$path sudut kiri atas harus transparan');
            final int center = ((image.height ~/ 2) * image.width + image.width ~/ 2) * 4 + 3;
            expect(bytes.getUint8(center), greaterThan(240), reason: '$path pusat harus buram');
          }
        }
      },
    );

    test('avatar sumber asli tetap ada sebagai bahan varian', () async {
      Future<(int, int)> size(String path) async {
        final ui.Codec codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
        final ui.Image image = (await codec.getNextFrame()).image;
        return (image.width, image.height);
      }

      expect(await size('assets/images/guru-viswa.png'), (1310, 1200));
      expect(await size('assets/images/murid-viswa.png'), (1310, 1200));
    });

    test('logo sumber asli tetap ada sebagai bahan varian', () async {
      Future<(int, int)> size(String path) async {
        final ui.Codec codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
        final ui.Image image = (await codec.getNextFrame()).image;
        return (image.width, image.height);
      }

      expect(await size('assets/images/logo.png'), (1491, 1055));
      expect(await size('assets/images/logo-unesa.png'), (1254, 1254));
      expect(File('tool/make_brand_assets.py').existsSync(), isTrue);
    });

    test('lima bobot Plus Jakarta Sans dan lisensi OFL tersedia', () async {
      for (final String weight in <String>['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
        final ByteData data = await rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf');
        expect(data.lengthInBytes, greaterThan(20000), reason: weight);
      }
      expect(File('assets/fonts/OFL.txt').readAsStringSync(), contains('SIL Open Font License'));
    });
  });

  group('ikon aplikasi', () {
    Future<(int, int)> size(String path) async {
      final ui.Codec codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
      final ui.Image image = (await codec.getNextFrame()).image;
      return (image.width, image.height);
    }

    Future<void> expectCatalog(String directory, {required bool opaque}) async {
      final Map<String, dynamic> contents =
          jsonDecode(File('$directory/Contents.json').readAsStringSync()) as Map<String, dynamic>;
      final Map<String, int> expected = <String, int>{};
      for (final Map<String, dynamic> entry
          in (contents['images'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        final String? name = entry['filename'] as String?;
        if (name == null) continue;
        final double points = double.parse((entry['size'] as String).split('x').first);
        final int scale = int.parse((entry['scale'] as String).replaceAll('x', ''));
        expected[name] = (points * scale).round();
      }
      expect(expected, isNotEmpty);
      for (final MapEntry<String, int> e in expected.entries) {
        final String path = '$directory/${e.key}';
        expect(await size(path), (e.value, e.value), reason: path);
        if (opaque) {
          expect(File(path).readAsBytesSync()[25], 2, reason: '$path harus RGB tanpa kanal alfa');
        }
      }
    }

    test('skrip pembuat ikon dan logo sumbernya tersedia', () {
      expect(File('tool/make_app_icons.py').existsSync(), isTrue);
      expect(File('assets/images/logo.png').existsSync(), isTrue);
    });

    test('Android: ikon peluncur dan latar depan adaptive berukuran sesuai kerapatan', () async {
      const String res = 'android/app/src/main/res';
      const Map<String, (int, int)> densities = <String, (int, int)>{
        'mdpi': (48, 108),
        'hdpi': (72, 162),
        'xhdpi': (96, 216),
        'xxhdpi': (144, 324),
        'xxxhdpi': (192, 432),
      };
      for (final MapEntry<String, (int, int)> e in densities.entries) {
        final (int legacy, int adaptive) = e.value;
        expect(await size('$res/mipmap-${e.key}/ic_launcher.png'), (legacy, legacy), reason: e.key);
        expect(await size('$res/mipmap-${e.key}/ic_launcher_foreground.png'), (
          adaptive,
          adaptive,
        ), reason: e.key);
      }
      final String xml = File('$res/mipmap-anydpi-v26/ic_launcher.xml').readAsStringSync();
      expect(xml, contains('<adaptive-icon'));
      expect(xml, contains('@mipmap/ic_launcher_foreground'));
      expect(xml, contains('@color/ic_launcher_background'));
      expect(
        File('$res/values/ic_launcher_background.xml').readAsStringSync(),
        contains('name="ic_launcher_background"'),
      );
      expect(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        contains('@mipmap/ic_launcher'),
      );
    });

    test('iOS: setiap ikon sesuai katalog dan tanpa kanal alfa', () async {
      await expectCatalog('ios/Runner/Assets.xcassets/AppIcon.appiconset', opaque: true);
    });

    test('macOS: setiap ikon sesuai katalog', () async {
      await expectCatalog('macos/Runner/Assets.xcassets/AppIcon.appiconset', opaque: false);
    });

    test('web: favicon dan ikon manifest berukuran benar', () async {
      for (final int side in <int>[192, 512]) {
        expect(await size('web/icons/Icon-$side.png'), (side, side));
        expect(await size('web/icons/Icon-maskable-$side.png'), (side, side));
      }
      final (int width, int height) = await size('web/favicon.png');
      expect(width, height);
      expect(width, greaterThanOrEqualTo(32));
    });

    test('Windows: app_icon.ico memuat tujuh ukuran 16 sampai 256 px', () {
      final List<int> bytes = File('windows/runner/resources/app_icon.ico').readAsBytesSync();
      expect(bytes.sublist(0, 4), <int>[0, 0, 1, 0]);
      final int count = bytes[4] | (bytes[5] << 8);
      final Set<int> widths = <int>{
        for (int i = 0; i < count; i++) bytes[6 + i * 16] == 0 ? 256 : bytes[6 + i * 16],
      };
      expect(widths, <int>{16, 24, 32, 48, 64, 128, 256});
    });
  });
}
