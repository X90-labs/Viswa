import 'question_models.dart';

class QuizConfig {
  const QuizConfig({
    this.perQuestion = const Duration(seconds: defaultSeconds),
    this.timeoutNotice = const Duration(milliseconds: 1400),
  });

  factory QuizConfig.fromSeconds(int seconds) {
    if (seconds < minSeconds || seconds > maxSeconds) return const QuizConfig();
    return QuizConfig(perQuestion: Duration(seconds: seconds));
  }

  factory QuizConfig.fromEnvironment() => QuizConfig.fromSeconds(
    const int.fromEnvironment('VISWA_QUIZ_SECONDS', defaultValue: defaultSeconds),
  );

  static const int defaultSeconds = 20;
  static const int minSeconds = 1;
  static const int maxSeconds = 600;

  final Duration perQuestion;
  final Duration timeoutNotice;

  int get seconds => perQuestion.inSeconds;
}

enum QuizOutcome { correct, incorrect, unanswered }

class QuizQuestionView {
  const QuizQuestionView({
    required this.id,
    required this.number,
    required this.total,
    required this.text,
    required this.topic,
    required this.difficulty,
    required this.options,
    this.image,
  });

  final String id;
  final int number;
  final int total;
  final String text;
  final String topic;
  final Difficulty difficulty;
  final String? image;
  final List<AnswerOption> options;
}

class QuizReviewItem {
  const QuizReviewItem({
    required this.number,
    required this.question,
    required this.selectedOptionId,
    required this.outcome,
  });

  final int number;
  final Question question;
  final String? selectedOptionId;
  final QuizOutcome outcome;

  AnswerOption? get selectedOption {
    final String? id = selectedOptionId;
    if (id == null) return null;
    for (final AnswerOption option in question.options) {
      if (option.id == id) return option;
    }
    return null;
  }

  AnswerOption get correctOption => question.correctOption;
}

class QuizResult {
  const QuizResult({required this.items});

  final List<QuizReviewItem> items;

  int get total => items.length;

  int get correct => _count(QuizOutcome.correct);

  int get incorrect => _count(QuizOutcome.incorrect);

  int get unanswered => _count(QuizOutcome.unanswered);

  double get score => total == 0 ? 0 : correct / total * 100;

  int get roundedScore => score.round();

  List<QuizReviewItem> get needsReview =>
      items.where((QuizReviewItem item) => item.outcome != QuizOutcome.correct).toList();

  int _count(QuizOutcome outcome) =>
      items.where((QuizReviewItem item) => item.outcome == outcome).length;
}

abstract final class QuizScoring {
  static QuizResult evaluate(QuestionBank bank, Map<String, String> submitted) {
    final List<QuizReviewItem> items = <QuizReviewItem>[];
    for (int i = 0; i < bank.questions.length; i++) {
      final Question question = bank.questions[i];
      final String? chosen = submitted[question.id];
      final QuizOutcome outcome = chosen == null
          ? QuizOutcome.unanswered
          : (chosen == question.correctOptionId ? QuizOutcome.correct : QuizOutcome.incorrect);
      items.add(
        QuizReviewItem(
          number: i + 1,
          question: question,
          selectedOptionId: chosen,
          outcome: outcome,
        ),
      );
    }
    return QuizResult(items: List<QuizReviewItem>.unmodifiable(items));
  }
}
