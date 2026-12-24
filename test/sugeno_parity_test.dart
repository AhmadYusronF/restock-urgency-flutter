import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:restock_urgency/core/brand_tokens.dart';
import 'package:restock_urgency/core/sugeno_engine.dart';

void main() {
  late SugenoEngine engine;
  late Map<String, dynamic> vectorsDoc;
  late String sumsContent;
  late List<int> rulesBytes;
  late List<int> vectorsBytes;

  setUpAll(() {
    rulesBytes = File('assets/rules/rules_sugeno_v2.json').readAsBytesSync();
    vectorsBytes = File('assets/rules/test_vectors_v2.json').readAsBytesSync();
    sumsContent = File('assets/rules/SHA256SUMS.txt').readAsStringSync();

    engine = SugenoEngine.fromJsonString(utf8.decode(rulesBytes));
    vectorsDoc =
        jsonDecode(utf8.decode(vectorsBytes)) as Map<String, dynamic>;
  });

  test('SHA256SUMS.txt matches bundled v2.0.0 rule pack and test vectors', () {
    final report = verifyChecksumsFromBytes(
      sumsContent: sumsContent,
      filesBytes: {
        'rules_sugeno_v2.json': rulesBytes,
        'test_vectors_v2.json': vectorsBytes,
      },
    );
    expect(report.ok, isTrue, reason: report.mismatches.join('; '));
    expect(report.releaseTag, equals('v2.0.0'));
    expect(engine.releaseTag, equals('v2.0.0'));
    expect(engine.totalRules, equals(81));
  });

  test('15/15 golden test vectors match category and |Z_dart - Z_py| <= 0.05', () {
    final golden =
        (vectorsDoc['golden_vectors'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(golden.length, equals(15));

    var categoryMatches = 0;
    var maxDiff = 0.0;

    for (final vec in golden) {
      final id = vec['id'] as String;
      final inputsRaw = vec['inputs'] as Map<String, dynamic>;
      final inputs = <String, Object?>{
        for (final e in inputsRaw.entries) e.key: e.value,
      };
      final expectedExact = (vec['expected_z_score_exact'] as num).toDouble();
      final expectedCat = vec['expected_category_id'] as String;
      final expectedSumAlpha = (vec['expected_sum_alpha'] as num).toDouble();
      final tolerance = (vec['tolerance'] as num).toDouble();

      final res = engine.infer(inputs);
      expect(res.ok, isTrue, reason: '$id failed: ${res.errorCode}');
      expect(res.errorCode, isNull);

      final diff = (res.zScore! - expectedExact).abs();
      if (diff > maxDiff) maxDiff = diff;
      expect(
        diff,
        lessThanOrEqualTo(tolerance),
        reason: '$id: z_dart=${res.zScore}, z_py=$expectedExact, diff=$diff',
      );
      expect(
        (res.sumAlpha - expectedSumAlpha).abs(),
        lessThanOrEqualTo(0.001),
        reason: '$id: sum_alpha mismatch',
      );
      expect(
        res.categoryId,
        equals(expectedCat),
        reason: '$id: category mismatch',
      );
      if (res.categoryId == expectedCat) {
        categoryMatches++;
      }
    }

    expect(categoryMatches, equals(15));
    expect(maxDiff, lessThanOrEqualTo(0.05));
    // Print concise parity evidence for test logs
    // ignore: avoid_print
    print('PARITY_CHECK: $categoryMatches/15 category match, max_abs_diff=${maxDiff.toStringAsFixed(6)}');
  });

  test('edge cases including ERR_ZERO_ALPHA and ERR_INVALID_INPUT match spec', () {
    final edges =
        (vectorsDoc['edge_cases'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(edges, isNotEmpty);

    for (final edge in edges) {
      final id = edge['id'] as String;
      final inputsRaw = edge['inputs'] as Map<String, dynamic>;
      final inputs = <String, Object?>{
        for (final e in inputsRaw.entries) e.key: e.value,
      };
      final expectedErr = edge['expected_error'] as String?;
      final mode = edge['synthetic_test_mode'] as String?;

      final res = engine.infer(
        inputs,
        rulesOverride: mode == 'empty_rule_set' ? const [] : null,
      );

      if (expectedErr != null) {
        expect(res.ok, isFalse, reason: '$id expected error $expectedErr');
        expect(res.errorCode, equals(expectedErr), reason: id);
        expect(res.zScore, isNull, reason: '$id must not emit silent fallback');
      } else {
        expect(res.ok, isTrue, reason: '$id failed: ${res.errorCode}');
        final expectedExact = (edge['expected_z_score_exact'] as num).toDouble();
        final expectedCat = edge['expected_category_id'] as String;
        final tolerance = (edge['tolerance'] as num).toDouble();
        expect((res.zScore! - expectedExact).abs(), lessThanOrEqualTo(tolerance), reason: id);
        expect(res.categoryId, equals(expectedCat), reason: id);
      }
    }
  });

  test('Indonesian decimal comma formatting and X3 helper labels', () {
    expect(formatIdDecimal(69.81), equals('69,81'));
    expect(formatIdDecimal(69.5727), equals('69,57'));
    expect(engine.x3BandLabel(1), equals('Sepi'));
    expect(engine.x3BandLabel(6), equals('Normal'));
    expect(engine.x3BandLabel(10), equals('Ramai'));
  });
}
