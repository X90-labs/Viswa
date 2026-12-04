import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/asset_catalog.dart';
import '../core/audio/sfx.dart';
import '../core/audio/soloud_sfx_engine.dart';
import '../core/time/app_clock.dart';
import '../features/materials/data/materials_repository.dart';
import '../features/question_bank/data/question_repository.dart';
import '../features/question_bank/domain/quiz_models.dart';
import '../features/question_bank/state/quiz_session.dart';
import '../features/role/domain/teacher_access.dart';
import '../features/role/state/role_session.dart';
import '../features/role/state/teacher_access_controller.dart';
import '../features/virtual_lab/engine/audio_engine.dart';
import '../features/virtual_lab/engine/soloud_audio_engine.dart';

class AppServices {
  AppServices({
    required this.bundle,
    AudioEngine Function()? audioEngineFactory,
    SfxEngine? sfxEngine,
    AppClock? clock,
    QuizConfig? quizConfig,
    TeacherAccessCodeVerifier? teacherVerifier,
    Duration teacherMinCheck = const Duration(milliseconds: 350),
  }) : catalog = AssetCatalog(bundle),
       audioEngineFactory = audioEngineFactory ?? SoLoudAudioEngine.new,
       clock = clock ?? SystemClock(),
       quizConfig = quizConfig ?? const QuizConfig() {
    materials = MaterialsRepository(bundle, catalog);
    questions = QuestionRepository(bundle, catalog);
    quizSessions = QuizSessions(config: this.quizConfig, clock: this.clock);
    sfx = SfxController(sfxEngine ?? SoLoudSfxEngine());
    roleSession = RoleSession(onRoleCleared: _onRoleCleared);
    teacherAccess = TeacherAccessController(
      verifier: teacherVerifier ?? ConfiguredCodeVerifier.fromEnvironment(),
      clock: this.clock,
      minCheck: teacherMinCheck,
      onGranted: roleSession.enterTeacher,
    );
  }

  factory AppServices.production() =>
      AppServices(bundle: rootBundle, quizConfig: QuizConfig.fromEnvironment());

  final AssetBundle bundle;
  final AssetCatalog catalog;
  final AudioEngine Function() audioEngineFactory;
  final AppClock clock;
  final QuizConfig quizConfig;
  late final QuizSessions quizSessions;
  late final MaterialsRepository materials;
  late final QuestionRepository questions;
  late final SfxController sfx;
  late final RoleSession roleSession;
  late final TeacherAccessController teacherAccess;

  void _onRoleCleared() {
    quizSessions.clear();
    teacherAccess.reset();
  }

  void dispose() {
    quizSessions.clear();
    teacherAccess.dispose();
    roleSession.dispose();
    sfx.dispose();
  }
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
