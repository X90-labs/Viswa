import 'package:app/app/app.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/materials/domain/material_models.dart';
import 'package:app/features/materials/presentation/material_detail_screen.dart';
import 'package:app/features/materials/presentation/materials_screen.dart';
import 'package:app/features/materials/presentation/page_reader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support.dart';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('materi PPT dan LKM: kosong atau dapat dibuka dan dinavigasi', (
    WidgetTester tester,
  ) async {
    final Device device = Device(tester, binding);
    await device.prepareScreenshots();
    await tester.pumpWidget(const ViswaApp());
    await device.enterStudent();
    await tester.tap(device.navItem(AppStrings.navMaterials));
    await device.waitFor(find.byType(MaterialsScreen));

    for (final MaterialKind kind in MaterialKind.values) {
      final String noun = kind.pageNounCapitalized;
      await tester.tap(find.descendant(of: find.byType(TabBar), matching: find.text(kind.label)));
      await device.settle();

      final List<Map<String, Object?>> items = await device.materialItems(kind.wire);
      if (items.isEmpty) {
        await device.waitFor(find.text('Materi belum tersedia'));
        await device.shot('m-${kind.wire}-kosong');
        continue;
      }

      final String title = items.first['title']! as String;
      final Map<String, Object?> source = kind == MaterialKind.lkm
          ? ((items.first['variants']! as Map<String, Object?>)['student']
                    as Map<String, Object?>?) ??
                <String, Object?>{}
          : items.first;
      if (source['pages'] == null) {
        await device.waitFor(find.text('Versi murid belum tersedia.'));
        await device.shot('m-${kind.wire}-varian-murid-kosong');
        continue;
      }
      final int pages = (source['pages']! as List<Object?>).length;
      await device.waitFor(find.text(title));
      await device.shot('m-${kind.wire}-daftar');
      await device.press(find.text(title));
      if (kind == MaterialKind.ppt) {
        await device.waitFor(find.byType(MaterialDetailScreen));
        await device.shot('m-${kind.wire}-detail');
        await device.press(find.text('Buka'));
      }
      await device.waitFor(find.text('$noun 1 dari $pages'));
      await device.shot('m-${kind.wire}-halaman-1');

      if (pages > 1) {
        await device.press(find.byTooltip('$noun berikutnya'));
        await device.waitFor(find.text('$noun 2 dari $pages'));
        await tester.fling(find.byType(PageView), const Offset(320, 0), 1500);
        await device.waitFor(find.text('$noun 1 dari $pages'));
        await device.settle(const Duration(milliseconds: 900));
      }

      await device.doubleTapAt(tester.getCenter(find.byType(PageView)));
      await device.waitFor(find.byTooltip('Setel ulang zoom'));
      await device.shot('m-${kind.wire}-zoom');
      await device.press(find.byTooltip('Setel ulang zoom'));
      await device.settle();
      expect(find.byTooltip('Setel ulang zoom'), findsNothing);

      await device.press(
        find.byTooltip(kind == MaterialKind.ppt ? 'Ikhtisar slide' : 'Lompat ke halaman'),
      );
      await device.settle(const Duration(milliseconds: 800));
      await device.shot('m-${kind.wire}-ikhtisar');
      await tester.tap(
        find.descendant(of: find.byType(GridView), matching: find.text('$pages')).last,
      );
      await device.waitFor(find.text('$noun $pages dari $pages'));
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(of: find.byType(PageReaderScreen), matching: find.byType(BackButton)),
      );
      await device.settle();
      expect(find.byType(PageReaderScreen), findsNothing);
      if (kind == MaterialKind.ppt) {
        await tester.tap(
          find.descendant(of: find.byType(MaterialDetailScreen), matching: find.byType(BackButton)),
        );
        await device.settle();
        expect(find.byType(MaterialDetailScreen), findsNothing);
      }
    }
    expect(tester.takeException(), isNull);
  });
}
