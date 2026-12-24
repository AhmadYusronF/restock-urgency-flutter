import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'csv_codec.dart';
import 'evaluation_record.dart';

const String kCreateEvaluationsTableSql = '''
CREATE TABLE IF NOT EXISTS evaluations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at_iso TEXT NOT NULL,
  x1_sisa_stok INTEGER NOT NULL CHECK (x1_sisa_stok >= 0 AND x1_sisa_stok <= 150),
  x2_terjual INTEGER NOT NULL CHECK (x2_terjual >= 0 AND x2_terjual <= 600),
  x3_cuaca_tren INTEGER NOT NULL CHECK (x3_cuaca_tren >= 1 AND x3_cuaca_tren <= 10),
  x4_momentum INTEGER NOT NULL CHECK (x4_momentum >= 1 AND x4_momentum <= 3),
  z_score REAL NOT NULL CHECK (z_score >= 0.0 AND z_score <= 100.0),
  category_id TEXT NOT NULL CHECK (category_id IN ('tunda_beli', 'pertimbangkan', 'beli_bal')),
  sum_alpha REAL NOT NULL CHECK (sum_alpha > 0.0),
  low_alpha_flag INTEGER NOT NULL CHECK (low_alpha_flag IN (0, 1)),
  rule_pack_tag TEXT NOT NULL,
  note TEXT NOT NULL DEFAULT ''
)
''';

const String kCreateEvaluationsIndexSql = '''
CREATE INDEX IF NOT EXISTS idx_evaluations_created_at
ON evaluations (created_at_iso DESC)
''';

/// Result of a transactional CSV import into SQLite.
class CsvImportResult {
  const CsvImportResult({
    required this.ok,
    this.importedCount = 0,
    this.errorCode,
    this.errorMessage,
  });

  final bool ok;
  final int importedCount;
  final String? errorCode;
  final String? errorMessage;
}

/// Local-only SQLite repository for `evaluations` (`03-design.md` §4.2).
class EvaluationDb {
  EvaluationDb(this._db);

  final Database _db;

  static Future<EvaluationDb> open({String? pathOverride}) async {
    final String dbPath;
    if (pathOverride != null) {
      dbPath = pathOverride;
    } else {
      final dir = await getDatabasesPath();
      dbPath = p.join(dir, 'restock_urgency.db');
    }

    final db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (database, version) async {
        await database.execute(kCreateEvaluationsTableSql);
        await database.execute(kCreateEvaluationsIndexSql);
      },
    );
    return EvaluationDb(db);
  }

  /// Exposed strictly for tests using `sqflite_common_ffi` in-memory databases.
  static Future<EvaluationDb> fromDatabase(Database db) async {
    await db.execute(kCreateEvaluationsTableSql);
    await db.execute(kCreateEvaluationsIndexSql);
    return EvaluationDb(db);
  }

  Future<int> insert(EvaluationRecord record) {
    return _db.insert('evaluations', record.toMap(includeId: false));
  }

  Future<List<EvaluationRecord>> listAll({String? categoryFilter}) async {
    final hasFilter = categoryFilter != null && categoryFilter.isNotEmpty;
    final rows = await _db.query(
      'evaluations',
      where: hasFilter ? 'category_id = ?' : null,
      whereArgs: hasFilter ? [categoryFilter] : null,
      orderBy: 'created_at_iso DESC, id DESC',
    );
    return rows.map(EvaluationRecord.fromMap).toList();
  }

  Future<int> deleteById(int id) {
    return _db.delete('evaluations', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAll() {
    return _db.delete('evaluations');
  }

  Future<String> exportCsv() async {
    final rows = await listAll();
    return exportEvaluationsToCsv(rows);
  }

  /// Validate CSV and insert all rows atomically inside a SQLite transaction.
  Future<CsvImportResult> importCsv(String csvContent) async {
    final parsed = parseAndValidateCsv(csvContent);
    if (!parsed.ok) {
      return CsvImportResult(
        ok: false,
        errorCode: parsed.errorCode ?? errCsvSchema,
        errorMessage: parsed.errorMessage ?? 'Skema CSV tidak valid.',
      );
    }

    try {
      await _db.transaction((txn) async {
        for (final record in parsed.records) {
          await txn.insert('evaluations', record.toMap(includeId: false));
        }
      });
      return CsvImportResult(ok: true, importedCount: parsed.records.length);
    } catch (e) {
      return CsvImportResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Gagal menyimpan data CSV dalam transaksi: $e',
      );
    }
  }

  Future<void> close() => _db.close();
}
