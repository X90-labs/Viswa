import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/time/app_clock.dart';
import '../domain/question_models.dart';
import '../domain/quiz_models.dart';

enum QuizPhase { ready, answering, submitted, timedOut, completed }

enum QuizEvent { started, submitted, timedOut, advanced, completed }

class QuizSession extends ChangeNotifier {
  QuizSession({
    required this.bank,
    required this.config,
    required this.clock,
    this.tick = const Duration(milliseconds: 200),
  }) : _remainingSeconds = ValueNotifier<int>(config.perQuestion.inSeconds);

  final QuestionBank bank;
  final QuizConfig config;
  final Duration tick;
  final AppClock clock;
  final ValueNotifier<int> _remainingSeconds;
  final StreamController<QuizEvent> _events = StreamController<QuizEvent>.broadcast(sync: true);
  final Map<String, String> _submitted = <String, String>{};

  QuizPhase _phase = QuizPhase.ready;
  int _index = 0;
  String? _selected;
  QuizResult? _result;
  PeriodicHandle? _handle;
  Duration _budget = Duration.zero;
  Duration _since = Duration.zero;
  bool _paused = false;
  bool _disposed = false;

  QuizPhase get phase => _phase;

  Stream<QuizEvent> get events => _events.stream;

  ValueListenable<int> get remainingSeconds => _remainingSeconds;

  int get total => bank.questions.length;

  int get index => _index;

  int get number => _index + 1;

  bool get isLast => _index >= total - 1;

  bool get isPaused => _paused;

  bool get hasTimer => _handle != null;

  String? get selectedOptionId => _selected;

  bool get canSubmit => _phase == QuizPhase.answering && _selected != null;

  bool get isLocked => _phase == QuizPhase.submitted || _phase == QuizPhase.timedOut;

  int get submittedCount => _submitted.length;

  Duration get remaining {
    if (_phase != QuizPhase.answering) return Duration.zero;
    return _leftNow();
  }

  double get remainingFraction {
    final int whole = config.perQuestion.inMilliseconds;
    if (whole == 0) return 0;
    return (remaining.inMilliseconds / whole).clamp(0.0, 1.0);
  }

  QuizQuestionView? get currentView {
    if (_phase == QuizPhase.ready || _phase == QuizPhase.completed) return null;
    final Question question = bank.questions[_index];
    return QuizQuestionView(
      id: question.id,
      number: number,
      total: total,
      text: question.text,
      topic: question.topic,
      difficulty: question.difficulty,
      image: question.image,
      options: question.options,
    );
  }

  QuizResult? get result => _phase == QuizPhase.completed ? _result : null;

  void start() {
    if (_disposed || _phase != QuizPhase.ready) return;
    _emit(QuizEvent.started);
    _beginQuestion();
  }

  void select(String optionId) {
    if (_disposed || _phase != QuizPhase.answering) return;
    final Question question = bank.questions[_index];
    if (!question.options.any((AnswerOption option) => option.id == optionId)) {
      throw ArgumentError.value(optionId, 'optionId', 'bukan opsi soal ${question.id}');
    }
    if (_selected == optionId) return;
    _selected = optionId;
    notifyListeners();
  }

  bool submit() {
    if (_disposed || !canSubmit) return false;
    _submitted[bank.questions[_index].id] = _selected!;
    _stopTimer();
    _phase = QuizPhase.submitted;
    _emit(QuizEvent.submitted);
    notifyListeners();
    return true;
  }

  void next() {
    if (_disposed || _phase != QuizPhase.submitted) return;
    _advance();
  }

  void pause() {
    if (_disposed || _paused) return;
    if (_phase != QuizPhase.answering && _phase != QuizPhase.timedOut) return;
    _paused = true;
    _budget = _leftNow();
    if (_budget.isNegative) _budget = Duration.zero;
    _cancelHandle();
  }

  void resume() {
    if (_disposed || !_paused) return;
    _paused = false;
    if (_phase == QuizPhase.answering || _phase == QuizPhase.timedOut) _startTimer();
  }

  void _beginQuestion() {
    _selected = null;
    _phase = QuizPhase.answering;
    _budget = config.perQuestion;
    _remainingSeconds.value = _secondsCeil(_budget);
    _paused = false;
    _startTimer();
    notifyListeners();
  }

  void _advance() {
    if (isLast) {
      _complete();
    } else {
      _index++;
      _emit(QuizEvent.advanced);
      _beginQuestion();
    }
  }

  void _complete() {
    _stopTimer();
    _selected = null;
    _result = QuizScoring.evaluate(bank, _submitted);
    _phase = QuizPhase.completed;
    _emit(QuizEvent.completed);
    notifyListeners();
  }

  void _startTimer() {
    _cancelHandle();
    _since = clock.now();
    _handle = clock.every(tick, _onTick);
  }

  void _stopTimer() {
    _cancelHandle();
    _budget = Duration.zero;
  }

  void _cancelHandle() {
    _handle?.cancel();
    _handle = null;
  }

  Duration _leftNow() => _budget - (clock.now() - _since);

  int _secondsCeil(Duration value) {
    if (value <= Duration.zero) return 0;
    return (value.inMilliseconds + 999) ~/ 1000;
  }

  void _onTick() {
    if (_disposed || _paused || _handle == null) return;
    final Duration left = _leftNow();
    if (_phase == QuizPhase.answering) {
      if (left <= Duration.zero) {
        _onTimeout();
      } else {
        _remainingSeconds.value = _secondsCeil(left);
      }
    } else if (_phase == QuizPhase.timedOut) {
      if (left <= Duration.zero) {
        _cancelHandle();
        _advance();
      }
    }
  }

  void _onTimeout() {
    _selected = null;
    _remainingSeconds.value = 0;
    _phase = QuizPhase.timedOut;
    _emit(QuizEvent.timedOut);
    notifyListeners();
    if (config.timeoutNotice <= Duration.zero) {
      _cancelHandle();
      _advance();
      return;
    }
    _budget = config.timeoutNotice;
    _since = clock.now();
  }

  void _emit(QuizEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cancelHandle();
    _events.close();
    _remainingSeconds.dispose();
    super.dispose();
  }
}

class QuizSessions {
  QuizSessions({required this.config, required this.clock});

  final QuizConfig config;
  final AppClock clock;
  QuizSession? _current;

  QuizSession? get current => _current;

  QuizSession begin(QuestionBank bank) {
    _current?.dispose();
    return _current = QuizSession(bank: bank, config: config, clock: clock);
  }

  void end() {
    _current?.dispose();
    _current = null;
  }

  void clear() => end();
}
