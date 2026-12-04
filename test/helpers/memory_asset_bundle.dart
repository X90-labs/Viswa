import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class MemoryAssetBundle extends CachingAssetBundle {
  MemoryAssetBundle(Map<String, Object> files)
    : _files = <String, Uint8List>{
        for (final MapEntry<String, Object> entry in files.entries)
          entry.key: entry.value is Uint8List
              ? entry.value as Uint8List
              : Uint8List.fromList(utf8.encode(entry.value as String)),
      };

  final Map<String, Uint8List> _files;
  final List<String> requested = <String>[];

  void put(String path, Object content) {
    _files[path] = content is Uint8List
        ? content
        : Uint8List.fromList(utf8.encode(content as String));
    clear();
  }

  void remove(String path) {
    _files.remove(path);
    clear();
  }

  void removeWhere(bool Function(String path) test) {
    _files.removeWhere((String path, Uint8List _) => test(path));
    clear();
  }

  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    if (key == 'AssetManifest.bin') {
      final ByteData? encoded = const StandardMessageCodec().encodeMessage(<String, Object>{
        for (final String path in _files.keys) path: <Object>[],
      });
      return encoded!;
    }
    final Uint8List? bytes = _files[key];
    if (bytes == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(bytes);
  }
}

final Uint8List kTinyPng = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0xF8,
  0xCF,
  0xC0,
  0xF0,
  0x1F,
  0x00,
  0x05,
  0x00,
  0x01,
  0xFF,
  0x89,
  0x99,
  0x3D,
  0x1D,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

String questionBankJson({
  String id = 'bank-a',
  String title = 'Bank A',
  List<Map<String, Object?>>? questions,
  int schemaVersion = 1,
}) {
  return jsonEncode(<String, Object?>{
    'schemaVersion': schemaVersion,
    'id': id,
    'title': title,
    'description': 'Deskripsi $title',
    'questions': questions ?? <Map<String, Object?>>[sampleQuestion('q1'), sampleQuestion('q2')],
  });
}

Map<String, Object?> sampleQuestion(
  String id, {
  String correct = 'b',
  String type = 'single_choice',
  String difficulty = 'easy',
  List<Map<String, String>>? options,
  Object? image,
}) {
  return <String, Object?>{
    'id': id,
    'type': type,
    'topic': 'frekuensi',
    'difficulty': difficulty,
    'text': 'Soal $id?',
    'options':
        options ??
        <Map<String, String>>[
          <String, String>{'id': 'a', 'text': 'Opsi A'},
          <String, String>{'id': 'b', 'text': 'Opsi B'},
          <String, String>{'id': 'c', 'text': 'Opsi C'},
        ],
    'correctOptionId': correct,
    'explanation': 'Penjelasan $id.',
    'image': ?image,
  };
}

String questionManifestJson(List<Map<String, Object?>> banks) =>
    jsonEncode(<String, Object?>{'schemaVersion': 1, 'banks': banks});

String materialManifestJson({
  String type = 'ppt',
  List<Map<String, Object?>> items = const <Map<String, Object?>>[],
  int schemaVersion = 1,
}) => jsonEncode(<String, Object?>{'schemaVersion': schemaVersion, 'type': type, 'items': items});

Map<String, Object?> materialItem({
  String id = 'gelombang',
  String title = 'Gelombang Bunyi',
  int pages = 3,
  String folder = 'assets/materials/ppt/gelombang',
  Object? pageCount,
  Object? aspectRatio,
}) {
  return <String, Object?>{
    'id': id,
    'title': title,
    'description': 'Materi $title',
    'pages': <String>[
      for (int i = 1; i <= pages; i++) '$folder/slide-${i.toString().padLeft(3, '0')}.png',
    ],
    'pageCount': ?pageCount,
    'aspectRatio': ?aspectRatio,
  };
}

String lkmManifestJson({List<Map<String, Object?>> items = const <Map<String, Object?>>[]}) =>
    jsonEncode(<String, Object?>{'schemaVersion': 2, 'type': 'lkm', 'items': items});

Map<String, Object?> lkmItem({
  String id = 'lkm-gelombang',
  String title = 'LKM Gelombang',
  int student = 2,
  int teacher = 3,
  double aspectRatio = 0.75,
}) {
  Map<String, Object?> variant(String role, int count) => <String, Object?>{
    'pageCount': count,
    'aspectRatio': aspectRatio,
    'pages': <String>[
      for (int i = 1; i <= count; i++)
        'assets/materials/lkm/$id/$role/page-${i.toString().padLeft(3, '0')}.png',
    ],
  };
  return <String, Object?>{
    'id': id,
    'title': title,
    'description': 'Materi $title',
    'variants': <String, Object?>{
      if (student > 0) 'student': variant('student', student),
      if (teacher > 0) 'teacher': variant('teacher', teacher),
    },
  };
}

Map<String, Object> lkmPages({String id = 'lkm-gelombang', int student = 2, int teacher = 3}) =>
    <String, Object>{
      for (int i = 1; i <= student; i++)
        'assets/materials/lkm/$id/student/page-${i.toString().padLeft(3, '0')}.png': kTinyPng,
      for (int i = 1; i <= teacher; i++)
        'assets/materials/lkm/$id/teacher/page-${i.toString().padLeft(3, '0')}.png': kTinyPng,
    };
