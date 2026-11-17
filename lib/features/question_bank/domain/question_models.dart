import 'dart:convert';

import '../../../core/data_validation.dart';

enum QuestionType {
  singleChoice('single_choice');

  const QuestionType(this.wire);

  final String wire;

  static QuestionType? fromWire(Object? value) {
    for (final QuestionType type in QuestionType.values) {
      if (type.wire == value) return type;
    }
    return null;
  }
}

enum Difficulty {
  easy('easy', 'Mudah'),
  medium('medium', 'Sedang'),
  hard('hard', 'Sulit');

  const Difficulty(this.wire, this.label);

  final String wire;
  final String label;

  static Difficulty? fromWire(Object? value) {
    for (final Difficulty level in Difficulty.values) {
      if (level.wire == value) return level;
    }
    return null;
  }
}

class AnswerOption {
  const AnswerOption({required this.id, required this.text});

  final String id;
  final String text;
}

class Question {
  const Question({
    required this.id,
    required this.type,
    required this.topic,
    required this.difficulty,
    required this.text,
    required this.options,
    required this.correctOptionId,
    required this.explanation,
    this.image,
  });

  final String id;
  final QuestionType type;
  final String topic;
  final Difficulty difficulty;
  final String text;
  final String? image;
  final List<AnswerOption> options;
  final String correctOptionId;
  final String explanation;

  AnswerOption get correctOption =>
      options.firstWhere((AnswerOption option) => option.id == correctOptionId);
}

class QuestionBank {
  const QuestionBank({
    required this.id,
    required this.title,
    required this.description,
    required this.questions,
  });

  final String id;
  final String title;
  final String description;
  final List<Question> questions;

  List<String> get topics {
    final List<String> result = <String>[];
    for (final Question question in questions) {
      if (!result.contains(question.topic)) result.add(question.topic);
    }
    return result;
  }
}

class ManifestEntry {
  const ManifestEntry({required this.id, required this.file, required this.questionCount});

  final String id;
  final String file;
  final int questionCount;
}

class QuestionManifest {
  const QuestionManifest({required this.banks});

  final List<ManifestEntry> banks;
}

abstract final class QuestionDataParser {
  static const int supportedSchema = 1;
  static final RegExp _fileName = RegExp(r'^[A-Za-z0-9._-]+\.json$');

  static Map<String, Object?> _decodeObject(String source, IssueCollector issues) {
    Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      issues.add('berkas', 'JSON tidak valid (${error.message})');
      issues.fail();
    }
    if (decoded is! Map<String, Object?>) {
      issues.add('berkas', 'akar JSON harus berupa objek');
      issues.fail();
    }
    return decoded;
  }

  static QuestionManifest parseManifest(String source, {String sourceName = 'manifest soal'}) {
    final IssueCollector issues = IssueCollector(sourceName);
    final Map<String, Object?> root = _decodeObject(source, issues);

    if (root['schemaVersion'] != supportedSchema) {
      issues.add(
        'schemaVersion',
        'harus bernilai $supportedSchema, ditemukan ${root['schemaVersion']}',
      );
    }
    final Object? rawBanks = root['banks'];
    if (rawBanks is! List<Object?>) {
      issues.add('banks', 'wajib berupa daftar');
      issues.fail();
    }

    final List<ManifestEntry> banks = <ManifestEntry>[];
    final Set<String> ids = <String>{};
    for (int i = 0; i < rawBanks.length; i++) {
      final String where = 'banks[$i]';
      final Object? raw = rawBanks[i];
      if (raw is! Map<String, Object?>) {
        issues.add(where, 'harus berupa objek');
        continue;
      }
      final String? id = issues.requireString(raw, 'id', where);
      if (id != null && !ids.add(id)) issues.add('$where.id', 'id "$id" sudah dipakai');
      final String? file = issues.requireString(raw, 'file', where);
      if (file != null && !_fileName.hasMatch(file)) {
        issues.add('$where.file', 'harus nama berkas .json tanpa folder: $file');
      }
      final Object? count = raw['questionCount'];
      if (count is! int || count < 0) {
        issues.add('$where.questionCount', 'harus bilangan bulat tak negatif');
      }
      if (id != null && file != null && _fileName.hasMatch(file) && count is int && count >= 0) {
        banks.add(ManifestEntry(id: id, file: file, questionCount: count));
      }
    }
    issues.throwIfAny();
    return QuestionManifest(banks: List<ManifestEntry>.unmodifiable(banks));
  }

  static QuestionBank parseBank(
    String source, {
    required AssetExists assetExists,
    String sourceName = 'bank soal',
  }) {
    final IssueCollector issues = IssueCollector(sourceName);
    final Map<String, Object?> root = _decodeObject(source, issues);

    if (root['schemaVersion'] != supportedSchema) {
      issues.add(
        'schemaVersion',
        'harus bernilai $supportedSchema, ditemukan ${root['schemaVersion']}',
      );
    }
    final String? id = issues.requireString(root, 'id', 'bank');
    final String? title = issues.requireString(root, 'title', 'bank');
    final Object? description = root['description'];
    if (description != null && description is! String) {
      issues.add('bank.description', 'harus berupa teks');
    }

    final Object? rawQuestions = root['questions'];
    if (rawQuestions is! List<Object?> || rawQuestions.isEmpty) {
      issues.add('questions', 'wajib berupa daftar dengan minimal satu soal');
      issues.fail();
    }

    final List<Question> questions = <Question>[];
    final Set<String> questionIds = <String>{};
    for (int i = 0; i < rawQuestions.length; i++) {
      final Question? parsed = _parseQuestion(
        rawQuestions[i],
        'questions[$i]',
        questionIds,
        assetExists,
        issues,
      );
      if (parsed != null) questions.add(parsed);
    }

    issues.throwIfAny();
    return QuestionBank(
      id: id!,
      title: title!,
      description: description is String ? description : '',
      questions: List<Question>.unmodifiable(questions),
    );
  }

  static Question? _parseQuestion(
    Object? raw,
    String where,
    Set<String> questionIds,
    AssetExists assetExists,
    IssueCollector issues,
  ) {
    if (raw is! Map<String, Object?>) {
      issues.add(where, 'harus berupa objek');
      return null;
    }
    final int before = issues.issues.length;

    final String? id = issues.requireString(raw, 'id', where);
    if (id != null && !questionIds.add(id)) issues.add('$where.id', 'id soal "$id" tidak unik');

    final QuestionType? type = QuestionType.fromWire(raw['type']);
    if (type == null) {
      issues.add('$where.type', 'tipe tidak didukung: ${raw['type']}');
    }
    final Difficulty? difficulty = Difficulty.fromWire(raw['difficulty']);
    if (difficulty == null) {
      issues.add('$where.difficulty', 'harus easy, medium, atau hard: ${raw['difficulty']}');
    }
    final String? topic = issues.requireString(raw, 'topic', where);
    final String? text = issues.requireString(raw, 'text', where);
    final String? explanation = issues.requireString(raw, 'explanation', where);

    final Object? rawImage = raw['image'];
    String? image;
    if (rawImage != null) {
      if (rawImage is String && assetExists(rawImage)) {
        image = rawImage;
      } else {
        issues.add('$where.image', 'referensi gambar tidak ditemukan: $rawImage');
      }
    }

    final List<AnswerOption> options = <AnswerOption>[];
    final Object? rawOptions = raw['options'];
    if (rawOptions is! List<Object?> || rawOptions.length < 2) {
      issues.add('$where.options', 'wajib berupa daftar dengan minimal dua opsi');
    } else {
      final Set<String> optionIds = <String>{};
      for (int o = 0; o < rawOptions.length; o++) {
        final Object? rawOption = rawOptions[o];
        if (rawOption is! Map<String, Object?>) {
          issues.add('$where.options[$o]', 'harus berupa objek');
          continue;
        }
        final String? optionId = issues.requireString(rawOption, 'id', '$where.options[$o]');
        final String? optionText = issues.requireString(rawOption, 'text', '$where.options[$o]');
        if (optionId != null && !optionIds.add(optionId)) {
          issues.add('$where.options[$o].id', 'id opsi "$optionId" tidak unik');
        }
        if (optionId != null && optionText != null) {
          options.add(AnswerOption(id: optionId, text: optionText));
        }
      }
    }

    final String? correct = issues.requireString(raw, 'correctOptionId', where);
    if (correct != null && !options.any((AnswerOption option) => option.id == correct)) {
      issues.add('$where.correctOptionId', 'merujuk opsi yang tidak ada: $correct');
    }

    if (issues.issues.length > before ||
        id == null ||
        type == null ||
        difficulty == null ||
        topic == null ||
        text == null ||
        explanation == null ||
        correct == null) {
      return null;
    }
    return Question(
      id: id,
      type: type,
      topic: topic,
      difficulty: difficulty,
      text: text,
      image: image,
      options: List<AnswerOption>.unmodifiable(options),
      correctOptionId: correct,
      explanation: explanation,
    );
  }
}
