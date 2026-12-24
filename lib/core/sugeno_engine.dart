import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Machine-readable error codes matching Python reference contracts.
const String errInvalidInput = 'ERR_INVALID_INPUT';
const String errZeroAlpha = 'ERR_ZERO_ALPHA';
const String errChecksumMismatch = 'ERR_CHECKSUM_MISMATCH';

/// Integer-only input bounds (DEC-05 / DEC-09).
class InputBounds {
  const InputBounds(this.min, this.max, this.unit, this.label);
  final int min;
  final int max;
  final String unit;
  final String label;
}

const Map<String, InputBounds> kInputBounds = {
  'X1': InputBounds(0, 150, 'pcs', 'Sisa Stok'),
  'X2': InputBounds(0, 600, 'pcs/bln', 'Barang Terjual'),
  'X3': InputBounds(1, 10, 'skala 1–10', 'Cuaca, Tren & Permintaan'),
  'X4': InputBounds(1, 3, 'skala 1–3', 'Momentum Bulan'),
};

const double kDefaultLowAlphaThreshold = 0.5;
const double kParityTolerance = 0.05;

/// Single triggered fuzzy rule trace entry.
class TriggeredRule {
  const TriggeredRule({
    required this.ruleId,
    required this.alpha,
    required this.zI,
    required this.sourceFlag,
    required this.contribution,
  });

  final String ruleId;
  final double alpha;
  final double zI;
  final String sourceFlag;
  final double contribution;
}

/// Result of Zero-Order Takagi-Sugeno inference.
class InferenceResult {
  const InferenceResult({
    required this.ok,
    required this.inputs,
    this.memberships = const {},
    this.triggeredRules = const [],
    this.sumAlpha = 0.0,
    this.zScore,
    this.zScoreRounded,
    this.categoryId,
    this.isLowAlpha = false,
    this.errorCode,
    this.errorMessage,
  });

  final bool ok;
  final Map<String, Object?> inputs;
  final Map<String, Map<String, double>> memberships;
  final List<TriggeredRule> triggeredRules;
  final double sumAlpha;
  final double? zScore;
  final double? zScoreRounded;
  final String? categoryId;
  final bool isLowAlpha;
  final String? errorCode;
  final String? errorMessage;

  int get triggeredRuleCount => triggeredRules.length;
  int get empiricalRuleCount =>
      triggeredRules.where((r) => r.sourceFlag == 'empirical').length;
  int get calibratedRuleCount =>
      triggeredRules.where((r) => r.sourceFlag != 'empirical').length;
}

/// Checksum verification report for pinned rule-pack assets.
class ChecksumReport {
  const ChecksumReport({
    required this.ok,
    this.releaseTag,
    this.errorCode,
    this.mismatches = const [],
  });

  final bool ok;
  final String? releaseTag;
  final String? errorCode;
  final List<String> mismatches;
}

/// Evaluate left_shoulder, triangular, or right_shoulder membership degree.
double evaluateMembership(Map<String, dynamic> setSpec, num x) {
  final mfType = setSpec['type'] as String;
  final params = setSpec['params'] as Map<String, dynamic>;

  switch (mfType) {
    case 'left_shoulder':
      final a = (params['a'] as num).toDouble();
      final b = (params['b'] as num).toDouble();
      if (x <= a) return 1.0;
      if (x >= b) return 0.0;
      return (b - x) / (b - a);
    case 'triangular':
      final a = (params['a'] as num).toDouble();
      final b = (params['b'] as num).toDouble();
      final c = (params['c'] as num).toDouble();
      if (x <= a || x >= c) return 0.0;
      if (x <= b) return (x - a) / (b - a);
      return (c - x) / (c - b);
    case 'right_shoulder':
      final a = (params['a'] as num).toDouble();
      final b = (params['b'] as num).toDouble();
      if (x <= a) return 0.0;
      if (x >= b) return 1.0;
      return (x - a) / (b - a);
    default:
      throw ArgumentError('Tipe fungsi keanggotaan tidak didukung: $mfType');
  }
}

/// Validate strict integer-only inputs within `[X1..X4]` bounds.
(bool, String?) validateInputs(Map<String, Object?> inputs) {
  for (final entry in kInputBounds.entries) {
    final varId = entry.key;
    final bounds = entry.value;
    if (!inputs.containsKey(varId) || inputs[varId] == null) {
      return (
        false,
        'Variabel $varId wajib diisi (bilangan bulat ${bounds.min}–${bounds.max}).',
      );
    }
    final value = inputs[varId];
    if (value is! int) {
      return (
        false,
        'Variabel $varId harus bilangan bulat (${bounds.min}–${bounds.max}), bukan desimal atau teks.',
      );
    }
    if (value < bounds.min || value > bounds.max) {
      return (
        false,
        'Variabel $varId berada di luar rentang valid (${bounds.min}–${bounds.max}).',
      );
    }
  }
  return (true, null);
}

/// Apply decision band cutoffs: `[0, 35)`, `[35, 65]`, `(65, 100]`.
String classifyScore(double z) {
  if (z < 35.0) return 'tunda_beli';
  if (z <= 65.0) return 'pertimbangkan';
  return 'beli_bal';
}

/// Round to [decimals] decimal places.
double _roundTo(double value, int decimals) {
  return double.parse(value.toStringAsFixed(decimals));
}

/// Verify SHA-256 digests from a `SHA256SUMS.txt` manifest against in-memory bytes.
ChecksumReport verifyChecksumsFromBytes({
  required String sumsContent,
  required Map<String, List<int>> filesBytes,
}) {
  String? releaseTag;
  final mismatches = <String>[];
  var checkedCount = 0;

  for (final rawLine in const LineSplitter().convert(sumsContent)) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      final idx = line.indexOf('release_tag:');
      if (idx != -1) {
        releaseTag = line.substring(idx + 'release_tag:'.length).trim();
      }
      continue;
    }
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) {
      mismatches.add('Format baris tidak valid: $line');
      continue;
    }
    final expected = parts[0].trim().toLowerCase();
    final filename = parts[1].trim();
    final bytes = filesBytes[filename];
    if (bytes == null) continue; // Only verify bundled subset present in app.
    final actual = sha256.convert(bytes).toString().toLowerCase();
    checkedCount++;
    if (actual != expected) {
      mismatches.add('Checksum tidak cocok untuk $filename');
    }
  }

  final ok = mismatches.isEmpty && checkedCount > 0;
  return ChecksumReport(
    ok: ok,
    releaseTag: releaseTag,
    errorCode: ok ? null : errChecksumMismatch,
    mismatches: mismatches,
  );
}

/// Immutable Zero-Order Takagi-Sugeno inference engine.
class SugenoEngine {
  SugenoEngine(Map<String, dynamic> rulePack)
      : _rulePack = rulePack,
        _variables = rulePack['variables'] as Map<String, dynamic>,
        _rules = (rulePack['rules'] as List<dynamic>)
            .cast<Map<String, dynamic>>(),
        lowAlphaThreshold =
            (rulePack['low_alpha_threshold'] as num?)?.toDouble() ??
                kDefaultLowAlphaThreshold;

  factory SugenoEngine.fromJsonString(String jsonStr) {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    return SugenoEngine(decoded);
  }

  final Map<String, dynamic> _rulePack;
  final Map<String, dynamic> _variables;
  final List<Map<String, dynamic>> _rules;
  final double lowAlphaThreshold;

  String get releaseTag => (_rulePack['release_tag'] ?? 'unknown').toString();
  String get schemaVersion =>
      (_rulePack['schema_version'] ?? 'unknown').toString();
  int get totalRules => _rules.length;

  Map<String, dynamic> get coverageMetadata =>
      (_rulePack['coverage_metadata'] as Map<String, dynamic>?) ?? const {};

  Map<String, Map<String, double>> fuzzify(Map<String, int> inputs) {
    final result = <String, Map<String, double>>{};
    for (final varId in const ['X1', 'X2', 'X3', 'X4']) {
      final varSpec = _variables[varId] as Map<String, dynamic>;
      final sets = varSpec['linguistic_sets'] as Map<String, dynamic>;
      result[varId] = {
        for (final entry in sets.entries)
          entry.key: evaluateMembership(
            entry.value as Map<String, dynamic>,
            inputs[varId]!,
          ),
      };
    }
    return result;
  }

  /// Plain-language dominant fuzzy band helper label for X3 (`1–10`).
  String x3BandLabel(int x3) {
    final clamped = x3.clamp(1, 10);
    final varSpec = _variables['X3'] as Map<String, dynamic>;
    final sets = varSpec['linguistic_sets'] as Map<String, dynamic>;
    final sepi = evaluateMembership(sets['sepi'] as Map<String, dynamic>, clamped);
    final normal =
        evaluateMembership(sets['normal'] as Map<String, dynamic>, clamped);
    final ramai =
        evaluateMembership(sets['ramai'] as Map<String, dynamic>, clamped);

    final active = <String>[];
    if (sepi > 0) active.add('Sepi');
    if (normal > 0) active.add('Normal');
    if (ramai > 0) active.add('Ramai');

    if (active.length == 1) return active.first;
    // Sort by highest membership degree for clear Bahasa Indonesia label
    final entries = <MapEntry<String, double>>[
      MapEntry('Sepi', sepi),
      MapEntry('Normal', normal),
      MapEntry('Ramai', ramai),
    ]..sort((a, b) => b.value.compareTo(a.value));
    final nonZero = entries.where((e) => e.value > 0).toList();
    if (nonZero.length >= 2) {
      return '${nonZero[0].key}–${nonZero[1].key}';
    }
    return nonZero.first.key;
  }

  /// Run Takagi-Sugeno inference.
  ///
  /// [rulesOverride] is strictly ephemeral for testing `ERR_ZERO_ALPHA`
  /// without mutating the pinned rule pack.
  InferenceResult infer(
    Map<String, Object?> inputs, {
    List<Map<String, dynamic>>? rulesOverride,
  }) {
    final (valid, errMsg) = validateInputs(inputs);
    if (!valid) {
      return InferenceResult(
        ok: false,
        inputs: Map<String, Object?>.from(inputs),
        errorCode: errInvalidInput,
        errorMessage: errMsg,
      );
    }

    final cleanInputs = <String, int>{
      'X1': inputs['X1']! as int,
      'X2': inputs['X2']! as int,
      'X3': inputs['X3']! as int,
      'X4': inputs['X4']! as int,
    };

    final memberships = fuzzify(cleanInputs);
    final activeRules = rulesOverride ?? _rules;

    final triggered = <TriggeredRule>[];
    var numerator = 0.0;
    var denominator = 0.0;

    for (final rule in activeRules) {
      final ant = rule['antecedents'] as Map<String, dynamic>;
      final m1 = memberships['X1']![ant['X1'] as String] ?? 0.0;
      final m2 = memberships['X2']![ant['X2'] as String] ?? 0.0;
      final m3 = memberships['X3']![ant['X3'] as String] ?? 0.0;
      final m4 = memberships['X4']![ant['X4'] as String] ?? 0.0;

      var alpha = m1;
      if (m2 < alpha) alpha = m2;
      if (m3 < alpha) alpha = m3;
      if (m4 < alpha) alpha = m4;

      if (alpha > 0.0) {
        final zI = (rule['z_i'] as num).toDouble();
        final contrib = alpha * zI;
        triggered.add(
          TriggeredRule(
            ruleId: rule['rule_id'] as String,
            alpha: alpha,
            zI: zI,
            sourceFlag: (rule['source_flag'] ?? 'calibrated').toString(),
            contribution: contrib,
          ),
        );
        numerator += contrib;
        denominator += alpha;
      }
    }

    if (denominator == 0.0) {
      return InferenceResult(
        ok: false,
        inputs: cleanInputs,
        memberships: memberships,
        triggeredRules: const [],
        sumAlpha: 0.0,
        zScore: null,
        zScoreRounded: null,
        categoryId: null,
        isLowAlpha: true,
        errorCode: errZeroAlpha,
        errorMessage:
            'Tidak ada aturan yang aktif (Σα = 0). Sistem tidak menggunakan nilai fallback diam-diam.',
      );
    }

    final z = numerator / denominator;
    return InferenceResult(
      ok: true,
      inputs: cleanInputs,
      memberships: memberships,
      triggeredRules: triggered,
      sumAlpha: denominator,
      zScore: z,
      zScoreRounded: _roundTo(z, 2),
      categoryId: classifyScore(z),
      isLowAlpha: denominator < lowAlphaThreshold,
      errorCode: null,
      errorMessage: null,
    );
  }
}
