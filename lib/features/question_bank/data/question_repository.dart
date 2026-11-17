import 'package:flutter/services.dart';

import '../../../core/asset_catalog.dart';
import '../../../core/assets.dart';
import '../../../core/data_validation.dart';
import '../domain/question_models.dart';

class BankEntryResult {
  const BankEntryResult({required this.entry, this.bank, this.issues = const <DataIssue>[]});

  final ManifestEntry entry;
  final QuestionBank? bank;
  final List<DataIssue> issues;

  bool get isOpenable => bank != null;

  String get detail =>
      <String>[entry.file, for (final DataIssue issue in issues) '• $issue'].join('\n');
}

class QuestionCatalog {
  const QuestionCatalog(this.entries);

  final List<BankEntryResult> entries;

  int get openableCount => entries.where((BankEntryResult e) => e.isOpenable).length;
}

class QuestionRepository {
  QuestionRepository(this._bundle, this._catalog);

  final AssetBundle _bundle;
  final AssetCatalog _catalog;
  QuestionCatalog? _cache;

  Future<QuestionCatalog> load({bool refresh = false}) async {
    if (!refresh) {
      final QuestionCatalog? cached = _cache;
      if (cached != null) return cached;
    }
    final String manifestSource = await _bundle.loadString(
      AppAssets.questionManifest,
      cache: false,
    );
    final QuestionManifest manifest = QuestionDataParser.parseManifest(
      manifestSource,
      sourceName: AppAssets.questionManifest,
    );
    final Set<String> assets = await _catalog.assets();
    final List<BankEntryResult> entries = await Future.wait(
      manifest.banks.map((ManifestEntry entry) => _loadBank(entry, assets)),
    );
    return _cache = QuestionCatalog(List<BankEntryResult>.unmodifiable(entries));
  }

  Future<BankEntryResult> _loadBank(ManifestEntry entry, Set<String> assets) async {
    final String path = '${AppAssets.questionDirectory}${entry.file}';
    try {
      final String source = await _bundle.loadString(path, cache: false);
      final QuestionBank bank = QuestionDataParser.parseBank(
        source,
        assetExists: assets.contains,
        sourceName: path,
      );
      final List<DataIssue> issues = <DataIssue>[
        if (bank.id != entry.id)
          DataIssue('id', 'manifest menyatakan "${entry.id}" tetapi berkas berisi "${bank.id}"'),
        if (bank.questions.length != entry.questionCount)
          DataIssue(
            'questionCount',
            'manifest menyatakan ${entry.questionCount} soal tetapi berkas berisi ${bank.questions.length}',
          ),
      ];
      if (issues.isNotEmpty) return BankEntryResult(entry: entry, issues: issues);
      return BankEntryResult(entry: entry, bank: bank);
    } on DataValidationException catch (error) {
      return BankEntryResult(entry: entry, issues: error.issues);
    } catch (error) {
      return BankEntryResult(
        entry: entry,
        issues: <DataIssue>[DataIssue(path, 'berkas tidak dapat dibaca ($error)')],
      );
    }
  }

  void clear() => _cache = null;
}
