import 'package:flutter/foundation.dart';

import '../core/assets.dart';
import '../features/materials/domain/material_models.dart';
import 'app_services.dart';

class InitResult {
  const InitResult({required this.logosAvailable, this.warnings = const <String>[]});

  final bool logosAvailable;
  final List<String> warnings;
}

class AppInitializer {
  AppInitializer(this.services);

  final AppServices services;

  Future<InitResult> run() async {
    services.catalog.invalidate();
    services.materials.clear();
    services.questions.clear();
    final Set<String> assets = await services.catalog.assets();
    final bool logos = assets.contains(AppAssets.logo) && assets.contains(AppAssets.logoUnesa);
    final List<String> warnings = <String>[
      if (!logos) 'Aset logo tidak lengkap; teks cadangan dipakai.',
    ];

    Future<void> warm(String name, Future<Object?> Function() load) async {
      try {
        await load();
      } catch (error) {
        debugPrint('Pemuatan awal $name gagal: $error');
        warnings.add('$name: $error');
      }
    }

    await Future.wait(<Future<void>>[
      warm('materi PPT', () => services.materials.load(MaterialKind.ppt)),
      warm('materi LKPD', () => services.materials.load(MaterialKind.lkpd)),
      warm('bank soal', services.questions.load),
    ]);
    return InitResult(logosAvailable: logos, warnings: warnings);
  }
}
