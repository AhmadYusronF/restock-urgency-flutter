import 'evaluation_record.dart';

/// Machine-readable CSV schema validation error code.
const String errCsvSchema = 'ERR_CSV_SCHEMA';

/// Exact CSV columns (excluding SQLite autoincrement `id`).
const List<String> kCsvColumns = [
  'created_at_iso',
  'x1_sisa_stok',
  'x2_terjual',
  'x3_cuaca_tren',
  'x4_momentum',
  'z_score',
  'category_id',
  'sum_alpha',
  'low_alpha_flag',
  'rule_pack_tag',
  'note',
];

const Set<String> _validCategoryIds = {
  'tunda_beli',
  'pertimbangkan',
  'beli_bal',
};

/// Result of parsing and validating CSV import text.
class CsvImportParseResult {
  const CsvImportParseResult({
    required this.ok,
    this.records = const [],
    this.errorCode,
    this.errorMessage,
  });

  final bool ok;
  final List<EvaluationRecord> records;
  final String? errorCode;
  final String? errorMessage;
}

/// Neutralize spreadsheet formula injection on leading `=`, `+`, `-`, `@`.
String sanitizeCsvFormula(String value) {
  if (value.isEmpty) return value;
  const triggers = ['=', '+', '-', '@'];
  if (triggers.any(value.startsWith)) {
    return "'$value";
  }
  return value;
}

/// Undo formula-neutralization apostrophe on re-import when appropriate.
String _unsanitizeCsvNote(String value) {
  if (value.length >= 2 && value.startsWith("'")) {
    final next = value[1];
    if (next == '=' || next == '+' || next == '-' || next == '@') {
      return value.substring(1);
    }
  }
  return value;
}

String _escapeCsvField(String raw) {
  final needsQuotes =
      raw.contains(',') || raw.contains('"') || raw.contains('\n') || raw.contains('\r');
  if (!needsQuotes) return raw;
  return '"${raw.replaceAll('"', '""')}"';
}

/// Export [records] to RFC 4180 CSV with formula-safe `note` column.
String exportEvaluationsToCsv(List<EvaluationRecord> records) {
  final buf = StringBuffer();
  buf.writeln(kCsvColumns.join(','));
  for (final r in records) {
    final safeNote = sanitizeCsvFormula(r.note);
    final fields = [
      r.createdAtIso,
      r.x1SisaStok.toString(),
      r.x2Terjual.toString(),
      r.x3CuacaTren.toString(),
      r.x4Momentum.toString(),
      r.zScore.toStringAsFixed(6),
      r.categoryId,
      r.sumAlpha.toStringAsFixed(6),
      r.lowAlphaFlag ? '1' : '0',
      r.rulePackTag,
      safeNote,
    ];
    buf.writeln(fields.map(_escapeCsvField).join(','));
  }
  return buf.toString();
}

/// Minimal strict RFC 4180 CSV row parser handling quoted fields & escaped quotes.
List<List<String>> _parseCsvRows(String input) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var i = 0;

  while (i < input.length) {
    final ch = input[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        i++;
        continue;
      }
      field.write(ch);
      i++;
      continue;
    }

    if (ch == '"') {
      inQuotes = true;
      i++;
      continue;
    }
    if (ch == ',') {
      row.add(field.toString());
      field.clear();
      i++;
      continue;
    }
    if (ch == '\r') {
      if (i + 1 < input.length && input[i + 1] == '\n') {
        i++;
      }
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
      i++;
      continue;
    }
    if (ch == '\n') {
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
      i++;
      continue;
    }
    field.write(ch);
    i++;
  }

  if (inQuotes) {
    throw const FormatException('Tanda kutip CSV tidak tertutup.');
  }

  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

int? _parseStrictInt(String raw) {
  final trimmed = raw.trim();
  if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) return null;
  return int.tryParse(trimmed);
}

/// Strictly parse and validate CSV content before a SQLite transaction.
CsvImportParseResult parseAndValidateCsv(String csvContent) {
  final cleaned = csvContent.trim();
  if (cleaned.isEmpty) {
    return const CsvImportParseResult(
      ok: false,
      errorCode: errCsvSchema,
      errorMessage: 'Isi CSV kosong.',
    );
  }

  final List<List<String>> rows;
  try {
    rows = _parseCsvRows(cleaned);
  } on FormatException catch (e) {
    return CsvImportParseResult(
      ok: false,
      errorCode: errCsvSchema,
      errorMessage: 'Format CSV tidak valid: ${e.message}',
    );
  }

  if (rows.isEmpty) {
    return const CsvImportParseResult(
      ok: false,
      errorCode: errCsvSchema,
      errorMessage: 'Header CSV tidak ditemukan.',
    );
  }

  final header = rows.first.map((h) => h.trim()).toList();
  if (header.length != kCsvColumns.length) {
    return CsvImportParseResult(
      ok: false,
      errorCode: errCsvSchema,
      errorMessage:
          'Jumlah kolom CSV harus ${kCsvColumns.length}, ditemukan ${header.length}.',
    );
  }
  for (var i = 0; i < kCsvColumns.length; i++) {
    if (header[i] != kCsvColumns[i]) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage:
            'Kolom ke-${i + 1} harus "${kCsvColumns[i]}", ditemukan "${header[i]}".',
      );
    }
  }

  final records = <EvaluationRecord>[];
  for (var rowIdx = 1; rowIdx < rows.length; rowIdx++) {
    final cols = rows[rowIdx];
    // Skip trailing blank lines
    if (cols.length == 1 && cols.first.trim().isEmpty) continue;
    final lineNo = rowIdx + 1;
    if (cols.length != kCsvColumns.length) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage:
            'Baris $lineNo memiliki ${cols.length} kolom (seharusnya ${kCsvColumns.length}).',
      );
    }

    final createdAt = cols[0].trim();
    if (DateTime.tryParse(createdAt) == null) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: format created_at_iso tidak valid.',
      );
    }

    final x1 = _parseStrictInt(cols[1]);
    final x2 = _parseStrictInt(cols[2]);
    final x3 = _parseStrictInt(cols[3]);
    final x4 = _parseStrictInt(cols[4]);
    if (x1 == null || x1 < 0 || x1 > 150) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: x1_sisa_stok harus bilangan bulat 0–150.',
      );
    }
    if (x2 == null || x2 < 0 || x2 > 600) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: x2_terjual harus bilangan bulat 0–600.',
      );
    }
    if (x3 == null || x3 < 1 || x3 > 10) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: x3_cuaca_tren harus bilangan bulat 1–10.',
      );
    }
    if (x4 == null || x4 < 1 || x4 > 3) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: x4_momentum harus bilangan bulat 1–3.',
      );
    }

    final z = double.tryParse(cols[5].trim());
    if (z == null || z.isNaN || z < 0.0 || z > 100.0) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: z_score harus angka 0–100.',
      );
    }

    final categoryId = cols[6].trim();
    if (!_validCategoryIds.contains(categoryId)) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage:
            'Baris $lineNo: category_id "$categoryId" tidak valid.',
      );
    }

    final sumAlpha = double.tryParse(cols[7].trim());
    if (sumAlpha == null || sumAlpha.isNaN || sumAlpha <= 0.0) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: sum_alpha harus lebih dari 0.',
      );
    }

    final lowAlphaRaw = cols[8].trim();
    if (lowAlphaRaw != '0' && lowAlphaRaw != '1') {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: low_alpha_flag harus 0 atau 1.',
      );
    }

    final rulePackTag = cols[9].trim();
    if (rulePackTag.isEmpty) {
      return CsvImportParseResult(
        ok: false,
        errorCode: errCsvSchema,
        errorMessage: 'Baris $lineNo: rule_pack_tag wajib diisi.',
      );
    }

    records.add(
      EvaluationRecord(
        createdAtIso: createdAt,
        x1SisaStok: x1,
        x2Terjual: x2,
        x3CuacaTren: x3,
        x4Momentum: x4,
        zScore: z,
        categoryId: categoryId,
        sumAlpha: sumAlpha,
        lowAlphaFlag: lowAlphaRaw == '1',
        rulePackTag: rulePackTag,
        note: _unsanitizeCsvNote(cols[10]),
      ),
    );
  }

  return CsvImportParseResult(ok: true, records: records);
}
