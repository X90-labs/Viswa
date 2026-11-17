import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/asset_catalog.dart';
import '../features/materials/data/materials_repository.dart';
import '../features/question_bank/data/question_repository.dart';
import '../features/question_bank/state/question_session.dart';
import '../features/virtual_lab/engine/audio_engine.dart';
import '../features/virtual_lab/engine/soloud_audio_engine.dart';

class AppServices {
  AppServices({required this.bundle, AudioEngine Function()? audioEngineFactory})
    : catalog = AssetCatalog(bundle),
      audioEngineFactory = audioEngineFactory ?? SoLoudAudioEngine.new,
      sessions = QuestionSessions() {
    materials = MaterialsRepository(bundle, catalog);
    questions = QuestionRepository(bundle, catalog);
  }

  factory AppServices.production() => AppServices(bundle: rootBundle);

  final AssetBundle bundle;
  final AssetCatalog catalog;
  final AudioEngine Function() audioEngineFactory;
  final QuestionSessions sessions;
  late final MaterialsRepository materials;
  late final QuestionRepository questions;
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final AppScope? scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di atas widget ini.');
    return scope!.services;
  }

  static AppServices read(BuildContext context) {
    final AppScope? scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di atas widget ini.');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
