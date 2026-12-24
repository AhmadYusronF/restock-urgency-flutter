import 'package:flutter_test/flutter_test.dart';
import 'package:restock_urgency/data/csv_codec.dart';
import 'package:restock_urgency/data/evaluation_db.dart';
import 'package:restock_urgency/data/evaluation_record.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<EvaluationDb> openMemoryDb() async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    return EvaluationDb.fromDatabase(db);
  }

  test('SQLite evaluations CRUD and CHECK constraints', () async {
    final repo = await openMemoryDb();
    addTearDown(repo.close);

    final id = await repo.insert(
      const EvaluationRecord(
        createdAtIso: '2026-12-24T10:00:00Z',
        x1SisaStok: 55,
        x2Terjual: 120,
        x3CuacaTren: 7,
        x4Momentum: 2,
        zScore: 69.57,
        categoryId: 'beli_bal',
        sumAlpha: 1.52381,
        lowAlphaFlag: false,
        rulePackTag: 'v2.0.0',
        note: 'Cek ulang rak belakang',
      ),
    );
    expect(id, greaterThan(0));

    final all = await repo.listAll();
    expect(all.length, equals(1));
    expect(all.first.categoryId, equals('beli_bal'));

    // CHECK constraint rejects out-of-range X1
    await expectLater(
      repo.insert(
        const EvaluationRecord(
          createdAtIso: '2026-12-24T10:05:00Z',
          x1SisaStok: 999,
          x2Terjual: 120,
          x3CuacaTren: 7,
          x4Momentum: 2,
          zScore: 50.0,
          categoryId: 'pertimbangkan',
          sumAlpha: 1.0,
          lowAlphaFlag: false,
          rulePackTag: 'v2.0.0',
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );

    await repo.deleteById(id);
    expect(await repo.listAll(), isEmpty);
  });

  test('CSV export neutralizes formula prefixes and round-trips safely', () {
    expect(sanitizeCsvFormula('=SUM(A1:A2)'), equals("'=SUM(A1:A2)"));
    expect(sanitizeCsvFormula('+1+1'), equals("'+1+1"));
    expect(sanitizeCsvFormula('-5+3'), equals("'-5+3"));
    expect(sanitizeCsvFormula('@cmd'), equals("'@cmd"));
    expect(sanitizeCsvFormula('Normal note'), equals('Normal note'));

    final csv = exportEvaluationsToCsv(const [
      EvaluationRecord(
        createdAtIso: '2026-12-24T10:00:00Z',
        x1SisaStok: 55,
        x2Terjual: 120,
        x3CuacaTren: 7,
        x4Momentum: 2,
        zScore: 69.572763,
        categoryId: 'beli_bal',
        sumAlpha: 1.52381,
        lowAlphaFlag: false,
        rulePackTag: 'v2.0.0',
        note: '=1+1',
      ),
    ]);
    expect(csv, contains("'=1+1"));

    final parsed = parseAndValidateCsv(csv);
    expect(parsed.ok, isTrue);
    expect(parsed.records.length, equals(1));
    expect(parsed.records.first.note, equals('=1+1'));
  });

  test('Transactional CSV import rejects invalid schema with ERR_CSV_SCHEMA', () async {
    final repo = await openMemoryDb();
    addTearDown(repo.close);

    // Valid row followed by decimal X1 row must roll back completely
    final badCsv = [
      kCsvColumns.join(','),
      '2026-12-24T10:00:00Z,55,120,7,2,69.57,beli_bal,1.52,0,v2.0.0,ok',
      '2026-12-24T10:01:00Z,55.5,120,7,2,69.57,beli_bal,1.52,0,v2.0.0,bad',
    ].join('\n');

    final res = await repo.importCsv(badCsv);
    expect(res.ok, isFalse);
    expect(res.errorCode, equals(errCsvSchema));
    expect(await repo.listAll(), isEmpty);

    // Valid CSV imports cleanly
    final goodCsv = [
      kCsvColumns.join(','),
      '2026-12-24T10:00:00Z,55,120,7,2,69.57,beli_bal,1.52,0,v2.0.0,baris 1',
      '2026-12-24T10:01:00Z,130,175,4,1,22.48,tunda_beli,0.74,0,v2.0.0,baris 2',
    ].join('\n');

    final okRes = await repo.importCsv(goodCsv);
    expect(okRes.ok, isTrue);
    expect(okRes.importedCount, equals(2));
    expect((await repo.listAll()).length, equals(2));
  });
}
