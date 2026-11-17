import 'package:flutter/foundation.dart';

import '../domain/question_models.dart';

enum AnswerProgress { unanswered, selected, checked }

class QuestionSession extends ChangeNotifier {
  QuestionSession(this.bank);

  final QuestionBank bank;

  int _index = 0;
  final Map<String, String> _selected = <String, String>{};
  final Set<String> _checked = <String>{};

  int get index => _index;
  int get length => bank.questions.length;
  Question get current => bank.questions[_index];
  bool get hasPrevious => _index > 0;
  bool get hasNext => _index < length - 1;

  String? selectedFor(Question question) => _selected[question.id];

  bool isChecked(Question question) => _checked.contains(question.id);

  AnswerProgress progressOf(Question question) {
    if (_checked.contains(question.id)) return AnswerProgress.checked;
    if (_selected.containsKey(question.id)) return AnswerProgress.selected;
    return AnswerProgress.unanswered;
  }

  bool? isCorrect(Question question) {
    if (!_checked.contains(question.id)) return null;
    return _selected[question.id] == question.correctOptionId;
  }

  bool get canCheck {
    final Question question = current;
    return _selected.containsKey(question.id) && !_checked.contains(question.id);
  }

  void select(String optionId) {
    final Question question = current;
    if (!question.options.any((AnswerOption option) => option.id == optionId)) {
      throw ArgumentError.value(optionId, 'optionId', 'bukan opsi soal ${question.id}');
    }
    if (_checked.contains(question.id)) return;
    _selected[question.id] = optionId;
    notifyListeners();
  }

  void check() {
    if (!canCheck) return;
    _checked.add(current.id);
    notifyListeners();
  }

  void retry() {
    final Question question = current;
    _selected.remove(question.id);
    _checked.remove(question.id);
    notifyListeners();
  }

  void goTo(int target) {
    if (target < 0 || target >= length) {
      throw RangeError.range(target, 0, length - 1, 'target');
    }
    if (target == _index) return;
    _index = target;
    notifyListeners();
  }

  void next() {
    if (hasNext) goTo(_index + 1);
  }

  void previous() {
    if (hasPrevious) goTo(_index - 1);
  }
}

class QuestionSessions {
  final Map<String, QuestionSession> _sessions = <String, QuestionSession>{};

  QuestionSession of(QuestionBank bank) =>
      _sessions.putIfAbsent(bank.id, () => QuestionSession(bank));

  void clear() {
    for (final QuestionSession session in _sessions.values) {
      session.dispose();
    }
    _sessions.clear();
  }
}
