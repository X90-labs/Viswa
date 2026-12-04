import 'package:flutter/widgets.dart';

class SemanticId extends StatelessWidget {
  const SemanticId(this.id, {super.key, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(identifier: id, container: true, explicitChildNodes: true, child: child);
  }
}

abstract final class Sid {
  static const welcomeStudent = 'welcome.student';
  static const welcomeTeacher = 'welcome.teacher';
  static const welcomeTitle = 'welcome.title';
  static const teacherAccessCode = 'teacher.access_code';
  static const teacherSubmitCode = 'teacher.submit_code';
  static const teacherToggleCode = 'teacher.toggle_code';
  static const teacherAccessError = 'teacher.access_error';
  static const teacherAccessBack = 'teacher.access_back';
  static const switchRole = 'role.switch';
  static const confirmSwitchRole = 'role.switch_confirm';
  static const roleBadge = 'role.badge';
  static const soundToggle = 'sound.toggle';
  static const navVirtualLab = 'navigation.virtual_lab';
  static const navHome = 'navigation.home';
  static const navMaterials = 'navigation.materials';
  static const navPractice = 'navigation.practice';
  static const homePractice = 'home.practice';
  static const homeMaterials = 'home.materials';
  static const homeOpenLab = 'home.open_lab';
  static const practiceBank = 'practice.bank';
  static const quizStart = 'quiz.start';
  static const quizQuestion = 'quiz.question';
  static const quizTimer = 'quiz.timer';
  static const quizProgress = 'quiz.progress';
  static const quizSubmit = 'quiz.answer.submit';
  static const quizNext = 'quiz.next';
  static const quizFinish = 'quiz.finish';
  static const quizConfirmation = 'quiz.confirmation';
  static const quizTimeout = 'quiz.timeout';
  static const quizExit = 'quiz.exit';
  static const quizResultScore = 'quiz.result.score';
  static const quizResultCorrect = 'quiz.result.correct';
  static const quizResultIncorrect = 'quiz.result.incorrect';
  static const quizResultUnanswered = 'quiz.result.unanswered';
  static const quizResultTotal = 'quiz.result.total';
  static const quizReview = 'quiz.review';
  static const quizReviewItem = 'quiz.review.item';
  static const quizRetry = 'quiz.retry';
  static const teacherQuestion = 'teacher.question';
  static const teacherCorrectAnswer = 'teacher.correct_answer';
  static const teacherExplanation = 'teacher.explanation';
  static const teacherNext = 'teacher.next';
  static const teacherPrevious = 'teacher.previous';
  static const materialsLkmStudent = 'materials.lkm.student';
  static const materialsLkmTeacher = 'materials.lkm.teacher';
  static const materialsTabPpt = 'materials.tab.ppt';
  static const materialsTabLkm = 'materials.tab.lkm';
  static const materialsVariantMissing = 'materials.variant_missing';

  static String option(String id) => 'quiz.answer.option_$id';
  static String gridCell(String scope, int number) => '$scope.cell_$number';
  static String bank(String id) => 'practice.bank.$id';
  static String lkmCard(String id) => 'materials.lkm.$id';
}
