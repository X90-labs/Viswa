import 'dart:io';

import 'package:app/core/data_validation.dart';
import 'package:app/features/materials/domain/material_models.dart';
import 'package:app/features/question_bank/domain/question_models.dart';
import 'package:app/features/role/domain/user_role.dart';

const String _questionDir = 'assets/questions';

final List<String> _errors = <String>[];
final List<String> _warnings = <String>[];

List<String> _declaredAssets(String pubspec) {
  final List<String> declared = <String>[];
  bool inAssets = false;
  for (final String line in pubspec.split('\n')) {
    if (RegExp(r'^\s{2}assets:\s*$').hasMatch(line)) {
      inAssets = true;
      continue;
    }
    if (inAssets) {
      final RegExpMatch? match = RegExp(r'^\s{4}-\s*(\S+)\s*$').firstMatch(line);
      if (match != null) {
        declared.add(match.group(1)!);
      } else if (line.trim().isNotEmpty && !line.startsWith('    ')) {
        inAssets = false;
      }
    }
  }
  return declared;
}

bool _covered(String path, List<String> declared) {
  for (final String entry in declared) {
    if (entry == path) return true;
    if (entry.endsWith('/') &&
        path.startsWith(entry) &&
        !path.substring(entry.length).contains('/')) {
      return true;
    }
  }
  return false;
}

void _report(String where, Object error) {
  if (error is DataValidationException) {
    for (final DataIssue issue in error.issues) {
      _errors.add('$where: ${issue.location}: ${issue.message}');
    }
  } else {
    _errors.add('$where: $error');
  }
}

void _checkQuestions(List<String> declared) {
  final File manifestFile = File('$_questionDir/manifest.json');
  if (!manifestFile.existsSync()) {
    _errors.add('$_questionDir/manifest.json tidak ditemukan');
    return;
  }
  bool assetExists(String path) => File(path).existsSync() && _covered(path, declared);

  final QuestionManifest manifest;
  try {
    manifest = QuestionDataParser.parseManifest(
      manifestFile.readAsStringSync(),
      sourceName: manifestFile.path,
    );
  } catch (error) {
    _report(manifestFile.path, error);
    return;
  }

  final Set<String> referenced = <String>{'manifest.json'};
  for (final ManifestEntry entry in manifest.banks) {
    referenced.add(entry.file);
    final String path = '$_questionDir/${entry.file}';
    final File file = File(path);
    if (!file.existsSync()) {
      _errors.add('$path: berkas bank tidak ditemukan');
      continue;
    }
    if (!_covered(path, declared)) {
      _errors.add('$path: belum dideklarasikan pada pubspec.yaml');
    }
    try {
      final QuestionBank bank = QuestionDataParser.parseBank(
        file.readAsStringSync(),
        assetExists: assetExists,
        sourceName: path,
      );
      if (bank.id != entry.id) {
        _errors.add('$path: id "${bank.id}" berbeda dari manifest "${entry.id}"');
      }
      if (bank.questions.length != entry.questionCount) {
        _errors.add(
          '$path: manifest menyatakan ${entry.questionCount} soal tetapi berkas berisi ${bank.questions.length}',
        );
      }
      stdout.writeln('  ${bank.id}: ${bank.questions.length} soal');
    } catch (error) {
      _report(path, error);
    }
  }

  for (final FileSystemEntity entity in Directory(_questionDir).listSync()) {
    if (entity is File && entity.path.endsWith('.json')) {
      final String name = entity.uri.pathSegments.last;
      if (!referenced.contains(name)) {
        _warnings.add('${entity.path}: tidak terdaftar pada manifest');
      }
    }
  }
}

void _checkMaterials(
  MaterialKind kind,
  String path,
  List<String> declared, {
  bool optional = false,
}) {
  final File file = File(path);
  if (!file.existsSync()) {
    if (!optional) _errors.add('$path tidak ditemukan');
    return;
  }
  if (!_covered(path, declared)) {
    _errors.add('$path: belum dideklarasikan pada pubspec.yaml');
  }
  try {
    final MaterialManifest manifest = MaterialManifestParser.parse(
      file.readAsStringSync(),
      kind,
      assetExists: (String asset) => File(asset).existsSync() && _covered(asset, declared),
      sourceName: path,
    );
    final String variants = kind.isRoleSpecific
        ? ' (murid ${manifest.entries.where((MaterialEntry e) => e.hasVariantFor(UserRole.student)).length}, guru ${manifest.entries.where((MaterialEntry e) => e.hasVariantFor(UserRole.teacher)).length})'
        : '';
    stdout.writeln('  ${kind.label} [$path]: ${manifest.entries.length} materi$variants');
    for (final MaterialEntry entry in manifest.entries) {
      if (kind.isRoleSpecific) {
        for (final UserRole role in UserRole.values) {
          if (!entry.hasVariantFor(role)) {
            _warnings.add('$path: ${entry.id} belum punya versi ${role.label.toLowerCase()}');
          }
        }
      }
    }
  } catch (error) {
    _report(path, error);
  }
}

void main() {
  final File pubspec = File('pubspec.yaml');
  if (!pubspec.existsSync()) {
    stderr.writeln('Jalankan dari akar proyek (pubspec.yaml tidak ditemukan).');
    exit(2);
  }
  final List<String> declared = _declaredAssets(pubspec.readAsStringSync());
  stdout.writeln('Aset dideklarasikan: ${declared.length} entri');

  for (final String required in <String>[
    'assets/images/logo.png',
    'assets/images/logo-unesa.png',
    'assets/images/guru-viswa.png',
    'assets/images/murid-viswa.png',
    for (final String scale in <String>['', '2.0x/', '3.0x/', '4.0x/']) ...<String>[
      'assets/brand/${scale}logo.png',
      'assets/brand/${scale}logo-unesa.png',
      'assets/brand/${scale}avatar-guru.png',
      'assets/brand/${scale}avatar-murid.png',
    ],
    'assets/fonts/PlusJakartaSans-Regular.ttf',
  ]) {
    if (!File(required).existsSync()) _errors.add('$required tidak ditemukan');
  }

  stdout.writeln('Materi:');
  _checkMaterials(MaterialKind.ppt, 'assets/materials/ppt/manifest.json', declared);
  _checkMaterials(MaterialKind.lkm, 'assets/materials/lkm/manifest.json', declared);
  _checkMaterials(
    MaterialKind.lkm,
    'assets/materials/lkpd/manifest.json',
    declared,
    optional: true,
  );
  stdout.writeln('Bank soal:');
  _checkQuestions(declared);

  for (final String warning in _warnings) {
    stdout.writeln('PERINGATAN  $warning');
  }
  for (final String error in _errors) {
    stderr.writeln('GAGAL       $error');
  }
  if (_errors.isEmpty) {
    stdout.writeln('Semua aset valid.');
  } else {
    stderr.writeln('${_errors.length} masalah ditemukan.');
    exit(1);
  }
}
