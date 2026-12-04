abstract final class QuizRoutes {
  static const String quiz = '/kuis';
  static const String result = '/kuis/hasil';
  static const String review = '/kuis/tinjau';

  static bool isQuizRoute(String? name) => name != null && name.startsWith(quiz);
}
