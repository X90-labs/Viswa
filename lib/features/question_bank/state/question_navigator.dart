import 'package:flutter/foundation.dart';

import '../domain/question_models.dart';

class QuestionNavigator extends ChangeNotifier {
  QuestionNavigator(this.bank);

  final QuestionBank bank;
  int _index = 0;

  int get index => _index;

  int get length => bank.questions.length;

  Question get current => bank.questions[_index];

  bool get hasPrevious => _index > 0;

  bool get hasNext => _index < length - 1;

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
