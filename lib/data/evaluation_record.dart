/// Local SQLite evaluation record matching `03-design.md` §4.2 schema.
class EvaluationRecord {
  const EvaluationRecord({
    this.id,
    required this.createdAtIso,
    required this.x1SisaStok,
    required this.x2Terjual,
    required this.x3CuacaTren,
    required this.x4Momentum,
    required this.zScore,
    required this.categoryId,
    required this.sumAlpha,
    required this.lowAlphaFlag,
    required this.rulePackTag,
    this.note = '',
  });

  final int? id;
  final String createdAtIso;
  final int x1SisaStok;
  final int x2Terjual;
  final int x3CuacaTren;
  final int x4Momentum;
  final double zScore;
  final String categoryId;
  final double sumAlpha;
  final bool lowAlphaFlag;
  final String rulePackTag;
  final String note;

  Map<String, Object?> toMap({bool includeId = false}) {
    final map = <String, Object?>{
      'created_at_iso': createdAtIso,
      'x1_sisa_stok': x1SisaStok,
      'x2_terjual': x2Terjual,
      'x3_cuaca_tren': x3CuacaTren,
      'x4_momentum': x4Momentum,
      'z_score': zScore,
      'category_id': categoryId,
      'sum_alpha': sumAlpha,
      'low_alpha_flag': lowAlphaFlag ? 1 : 0,
      'rule_pack_tag': rulePackTag,
      'note': note,
    };
    if (includeId && id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory EvaluationRecord.fromMap(Map<String, Object?> map) {
    return EvaluationRecord(
      id: map['id'] as int?,
      createdAtIso: map['created_at_iso'] as String,
      x1SisaStok: map['x1_sisa_stok'] as int,
      x2Terjual: map['x2_terjual'] as int,
      x3CuacaTren: map['x3_cuaca_tren'] as int,
      x4Momentum: map['x4_momentum'] as int,
      zScore: (map['z_score'] as num).toDouble(),
      categoryId: map['category_id'] as String,
      sumAlpha: (map['sum_alpha'] as num).toDouble(),
      lowAlphaFlag: (map['low_alpha_flag'] as int) == 1,
      rulePackTag: map['rule_pack_tag'] as String,
      note: (map['note'] as String?) ?? '',
    );
  }
}
