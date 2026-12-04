import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> _dartFiles(String root) =>
    Directory(root)
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList()
      ..sort((File a, File b) => a.path.compareTo(b.path));

String _rel(File f) => f.path.replaceAll('\\', '/');

class _Mode {
  _Mode.code() : quote = null, raw = false, triple = false;
  _Mode.string(this.quote, {required this.raw, required this.triple});

  final String? quote;
  final bool raw;
  final bool triple;
  int depth = 0;

  bool get isCode => quote == null;
}

List<int> dartCommentLines(String source) {
  final List<int> lines = <int>[];
  final List<_Mode> stack = <_Mode>[_Mode.code()];
  int line = 1;
  int i = 0;
  bool startsAt(String token) => source.startsWith(token, i);

  while (i < source.length) {
    final String c = source[i];
    final _Mode mode = stack.last;
    if (c == '\n') line++;

    if (mode.isCode) {
      if (startsAt('//') || startsAt('/*')) {
        lines.add(line);
        if (startsAt('//')) {
          while (i < source.length && source[i] != '\n') {
            i++;
          }
          continue;
        }
        final int end = source.indexOf('*/', i + 2);
        final int stop = end < 0 ? source.length : end + 2;
        line += '\n'.allMatches(source.substring(i, stop)).length;
        i = stop;
        continue;
      }
      if (c == '"' || c == "'") {
        final bool raw =
            i > 0 &&
            source[i - 1] == 'r' &&
            (i < 2 || !RegExp(r'[A-Za-z0-9_$]').hasMatch(source[i - 2]));
        final bool triple = startsAt(c * 3);
        stack.add(_Mode.string(c, raw: raw, triple: triple));
        i += triple ? 3 : 1;
        continue;
      }
      if (c == '{') {
        mode.depth++;
      } else if (c == '}') {
        if (mode.depth == 0 && stack.length > 1) {
          stack.removeLast();
          i++;
          continue;
        }
        mode.depth--;
      }
      i++;
      continue;
    }

    if (!mode.raw && c == r'\') {
      if (i + 1 < source.length && source[i + 1] == '\n') line++;
      i += 2;
      continue;
    }
    if (!mode.raw && startsAt(r'${')) {
      stack.add(_Mode.code());
      i += 2;
      continue;
    }
    final String closing = mode.triple ? mode.quote! * 3 : mode.quote!;
    if (startsAt(closing)) {
      stack.removeLast();
      i += closing.length;
      continue;
    }
    i++;
  }
  return lines;
}

List<int> hashCommentLines(String source) {
  final List<int> lines = <int>[];
  final List<String> all = source.split('\n');
  for (int n = 0; n < all.length; n++) {
    String? quote;
    final String text = all[n];
    for (int i = 0; i < text.length; i++) {
      final String c = text[i];
      if (quote != null) {
        if (c == r'\') {
          i++;
        } else if (c == quote) {
          quote = null;
        }
        continue;
      }
      if (c == '"' || c == "'") {
        quote = c;
      } else if (c == '#') {
        lines.add(n + 1);
        break;
      }
    }
  }
  return lines;
}

void main() {
  group('pemindai komentar', () {
    test('mendeteksi komentar baris, blok, dan dokumentasi', () {
      expect(dartCommentLines('int a = 1;\n// catatan\nint b = 2;'), <int>[2]);
      expect(dartCommentLines('/// dok\nclass A {}'), <int>[1]);
      expect(dartCommentLines('int a = 1; /* x\n y */ int b;\nint c; // z'), <int>[1, 3]);
    });

    test('mengabaikan // di dalam string, interpolasi, dan string raw', () {
      expect(dartCommentLines("const u = 'https://contoh.id';"), isEmpty);
      expect(dartCommentLines('const u = "a//b";'), isEmpty);
      expect(dartCommentLines("final s = 'x\${a ? '//' : 'b'}y';"), isEmpty);
      expect(dartCommentLines("final s = r'C:\\\\';\nfinal t = '//';"), isEmpty);
      expect(dartCommentLines("final s = '''\n// bukan komentar\n''';"), isEmpty);
      expect(dartCommentLines("final s = 'a\\'//';"), isEmpty);
      expect(dartCommentLines("final m = {'a': 1}; // ya"), <int>[1]);
    });

    test('mendeteksi # di Python dan YAML di luar string', () {
      expect(hashCommentLines('x = 1\n# komentar\ny = "#a"'), <int>[2]);
      expect(hashCommentLines("color: '#FFF'"), isEmpty);
      expect(hashCommentLines('key: value  # catatan'), <int>[1]);
    });
  });

  test('tidak ada komentar di kode Dart (lib, test, tool, integration_test)', () {
    final List<String> offenders = <String>[];
    for (final String root in <String>['lib', 'test', 'tool', 'integration_test']) {
      if (!Directory(root).existsSync()) continue;
      for (final File file in _dartFiles(root)) {
        final List<int> lines = dartCommentLines(file.readAsStringSync());
        if (lines.isNotEmpty) offenders.add('${_rel(file)}:${lines.join(',')}');
      }
    }
    expect(offenders, isEmpty);
  });

  test('tidak ada komentar di skrip Python dan konfigurasi YAML proyek', () {
    final List<File> files = <File>[
      ...Directory('tool').listSync().whereType<File>().where((File f) => f.path.endsWith('.py')),
      File('pubspec.yaml'),
      File('analysis_options.yaml'),
    ];
    final List<String> offenders = <String>[];
    for (final File file in files) {
      final List<int> lines = hashCommentLines(file.readAsStringSync());
      if (lines.isNotEmpty) offenders.add('${_rel(file)}:${lines.join(',')}');
    }
    expect(offenders, isEmpty);
  });

  test('warna mentah hanya didefinisikan di lib/core/design', () {
    final RegExp raw = RegExp(
      r'(?<![A-Za-z_])(Color\(0x|Color\.fromARGB|Color\.fromRGBO|Colors\.(?!transparent\b)[a-z])',
    );
    final List<String> offenders = <String>[
      for (final File file in _dartFiles('lib'))
        if (!_rel(file).startsWith('lib/core/design/') && raw.hasMatch(file.readAsStringSync()))
          _rel(file),
    ];
    expect(offenders, isEmpty);
  });

  test('tidak ada WebView, iframe, PhET, atau simulasi daring', () {
    final RegExp banned = RegExp(
      r'webview|iframe|phet|colorado\.edu|html_widget|url_launcher',
      caseSensitive: false,
    );
    final List<String> offenders = <String>[
      for (final File file in <File>[..._dartFiles('lib'), File('pubspec.yaml')])
        if (banned.hasMatch(file.readAsStringSync())) _rel(file),
    ];
    expect(offenders, isEmpty);
  });

  test('tidak ada akses jaringan atau URL di kode aplikasi', () {
    final RegExp network = RegExp(
      r'https?://|dart:io|HttpClient|package:http/|package:dio/|Socket\b',
    );
    final List<String> offenders = <String>[
      for (final File file in _dartFiles('lib'))
        if (network.hasMatch(file.readAsStringSync())) _rel(file),
    ];
    expect(offenders, isEmpty);
  });

  test('dependensi runtime hanya yang disetujui (offline)', () {
    final List<String> lines = File('pubspec.yaml').readAsLinesSync();
    final int start = lines.indexOf('dependencies:');
    final int end = lines.indexOf('dev_dependencies:');
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final Set<String> names = <String>{
      for (final String l in lines.sublist(start + 1, end))
        if (RegExp(r'^  [a-z_]+:').hasMatch(l)) l.trim().split(':').first,
    };
    expect(names, <String>{'flutter', 'flutter_localizations', 'flutter_soloud'});
  });

  test('lapisan domain dan fisika murni Dart tanpa Flutter', () {
    final List<File> pure = <File>[
      for (final Directory d
          in Directory('lib/features')
              .listSync(recursive: true)
              .whereType<Directory>()
              .where((Directory d) => d.path.endsWith('/domain') || d.path.endsWith('/physics')))
        ..._dartFiles(d.path),
    ];
    expect(pure, isNotEmpty);
    final RegExp ui = RegExp(
      r"import 'package:flutter/|import 'dart:ui'|import 'package:flutter_soloud",
    );
    final List<String> offenders = <String>[
      for (final File file in pure)
        if (ui.hasMatch(file.readAsStringSync())) _rel(file),
    ];
    expect(offenders, isEmpty);
  });

  test('tidak ada print di kode aplikasi', () {
    final List<String> offenders = <String>[
      for (final File file in _dartFiles('lib'))
        if (RegExp(r'(?<![A-Za-z_])print\(').hasMatch(file.readAsStringSync())) _rel(file),
    ];
    expect(offenders, isEmpty);
  });

  test('tidak ada penyimpanan jawaban, akun, atau skor', () {
    final RegExp banned = RegExp(
      r'shared_preferences|sqflite|hive|firebase|SharedPreferences|leaderboard',
      caseSensitive: false,
    );
    final List<String> offenders = <String>[
      for (final File file in <File>[..._dartFiles('lib'), File('pubspec.yaml')])
        if (banned.hasMatch(file.readAsStringSync())) _rel(file),
    ];
    expect(offenders, isEmpty);
  });

  group('pengaman fitur peran dan kuis', () {
    List<File> studentQuizFiles() => <File>[
      for (final File file in _dartFiles('lib/features/question_bank/presentation/student'))
        if (!file.path.endsWith('quiz_review_screen.dart') &&
            !file.path.endsWith('quiz_result_screen.dart'))
          file,
      File('lib/features/question_bank/state/quiz_session.dart'),
    ];

    test('kode kuis murid sebelum tinjauan tidak menyentuh kunci jawaban atau pembahasan', () {
      final RegExp key = RegExp(
        r'correctOption|explanation|\.correct\b|QuizReviewItem|needsReview',
      );
      final List<String> offenders = <String>[
        for (final File file in studentQuizFiles())
          if (key.hasMatch(file.readAsStringSync())) _rel(file),
      ];
      expect(studentQuizFiles(), isNotEmpty);
      expect(offenders, isEmpty);
    });

    test('layar hasil hanya memakai hitungan, bukan kunci jawaban', () {
      final String result = File(
        'lib/features/question_bank/presentation/student/quiz_result_screen.dart',
      ).readAsStringSync();
      expect(
        RegExp(r'correctOption|explanation|QuizReviewItem|needsReview|\.items\b').hasMatch(result),
        isFalse,
      );
      expect(result.contains('result.correct'), isTrue);
    });

    test('hanya layar tinjauan murid dan penampil guru yang menampilkan pembahasan', () {
      final List<String> offenders = <String>[
        for (final File file in _dartFiles('lib/features/question_bank/presentation'))
          if (file.readAsStringSync().contains('.explanation') &&
              !file.path.endsWith('quiz_review_screen.dart') &&
              !file.path.endsWith('teacher_question_screen.dart'))
            _rel(file),
      ];
      expect(offenders, isEmpty);
    });

    test('tidak ada penyimpanan atau serialisasi hasil kuis dan peran', () {
      final RegExp persist = RegExp(
        r'jsonEncode|File\(|Directory\(|RandomAccessFile|writeAsString|shared_preferences',
      );
      final List<String> offenders = <String>[
        for (final String dir in <String>[
          'lib/features/question_bank/state',
          'lib/features/question_bank/presentation/student',
          'lib/features/role',
        ])
          for (final File file in _dartFiles(dir))
            if (persist.hasMatch(file.readAsStringSync())) _rel(file),
        if (persist.hasMatch(
          File('lib/features/question_bank/domain/quiz_models.dart').readAsStringSync(),
        ))
          'lib/features/question_bank/domain/quiz_models.dart',
      ];
      expect(offenders, isEmpty);
    });

    test('kode akses guru tidak dicatat, tidak dicetak, dan tidak punya nilai bawaan', () {
      final List<File> files = <File>[
        ..._dartFiles('lib/features/role'),
        File('lib/app/app_services.dart'),
      ];
      final RegExp logging = RegExp(
        r'debugPrint\(|print\(|developer\.log|FlutterError\.reportError',
      );
      final List<String> logged = <String>[
        for (final File file in files)
          if (logging.hasMatch(file.readAsStringSync())) _rel(file),
      ];
      expect(logged, isEmpty);

      final RegExp withDefault = RegExp(r"VISWA_TEACHER_ACCESS_CODE'\s*,\s*defaultValue");
      final List<String> defaults = <String>[
        for (final File file in _dartFiles('lib'))
          if (withDefault.hasMatch(file.readAsStringSync())) _rel(file),
      ];
      expect(defaults, isEmpty);

      final List<String> readers = <String>[
        for (final File file in _dartFiles('lib'))
          if (file.readAsStringSync().contains('VISWA_TEACHER_ACCESS_CODE')) _rel(file),
      ];
      expect(readers, <String>['lib/features/role/domain/teacher_access.dart']);
    });

    test('pesan galat akses guru tidak memuat kode yang diketik', () {
      final String screen = File(
        'lib/features/role/presentation/teacher_access_screen.dart',
      ).readAsStringSync();
      expect(RegExp(r'\$\{?_code').hasMatch(screen), isFalse);
      expect(screen.contains('_code.text'), isTrue);
      expect(RegExp(r'label:\s*[^\n]*_code').hasMatch(screen), isFalse);
    });

    test('istilah tampilan: tidak ada LKPD di teks aplikasi', () {
      final RegExp legacy = RegExp(r'LKPD');
      final List<String> offenders = <String>[
        for (final File file in _dartFiles('lib'))
          if (legacy.hasMatch(file.readAsStringSync())) _rel(file),
      ];
      expect(offenders, isEmpty);
    });

    test('nama fitur Bank Soal dan pengenal semantik wajib tersedia', () {
      final String strings = File('lib/core/strings.dart').readAsStringSync();
      expect(strings.contains("navQuestions = 'Bank Soal'"), isTrue);
      final String ids = File('lib/shared/widgets/semantic_id.dart').readAsStringSync();
      for (final String id in <String>[
        'welcome.student',
        'welcome.teacher',
        'teacher.access_code',
        'teacher.submit_code',
        'quiz.start',
        'quiz.question',
        'quiz.timer',
        'quiz.answer.option_',
        'quiz.answer.submit',
        'quiz.next',
        'quiz.finish',
        'quiz.result.score',
        'quiz.review',
        'materials.lkm.student',
        'materials.lkm.teacher',
        'navigation.virtual_lab',
      ]) {
        expect(ids.contains("'$id"), isTrue, reason: id);
      }
    });

    test('mesin suara Lab tidak lagi memanggil deinit langsung pada singleton bersama', () {
      final String lab = File(
        'lib/features/virtual_lab/engine/soloud_audio_engine.dart',
      ).readAsStringSync();
      expect(lab.contains('deinit()'), isFalse);
      expect(lab.contains('SoLoudHost'), isTrue);
    });

    test('fisika dan jam simulasi Lab tidak mengimpor peran, kuis, atau efek suara', () {
      final RegExp coupling = RegExp(r'features/role|features/question_bank|core/audio/sfx');
      final List<String> offenders = <String>[
        for (final String dir in <String>[
          'lib/features/virtual_lab/physics',
          'lib/features/virtual_lab/domain',
          'lib/features/virtual_lab/rendering',
        ])
          for (final File file in _dartFiles(dir))
            if (coupling.hasMatch(file.readAsStringSync())) _rel(file),
      ];
      expect(offenders, isEmpty);
    });
  });
}
