import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/brand_tokens.dart';
import '../core/sugeno_engine.dart';
import '../data/evaluation_record.dart';
import '../widgets/shared_widgets.dart';

/// Screen 1 — `Kalkulator Urgensi` (DEC-22 Dir F3).
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.engine,
    required this.onSaveEvaluation,
  });

  final SugenoEngine engine;
  final Future<void> Function(EvaluationRecord record) onSaveEvaluation;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const int _defaultX1 = 55;
  static const int _defaultX2 = 120;
  static const int _defaultX3 = 7;
  static const int _defaultX4 = 2;

  late final TextEditingController _x1Ctrl;
  late final TextEditingController _x2Ctrl;

  int _x1 = _defaultX1;
  int _x2 = _defaultX2;
  int _x3 = _defaultX3;
  int _x4 = _defaultX4;

  String? _x1Error;
  String? _x2Error;

  @override
  void initState() {
    super.initState();
    _x1Ctrl = TextEditingController(text: _defaultX1.toString());
    _x2Ctrl = TextEditingController(text: _defaultX2.toString());
  }

  @override
  void dispose() {
    _x1Ctrl.dispose();
    _x2Ctrl.dispose();
    super.dispose();
  }

  void _reset() {
    FocusScope.of(context).unfocus();
    setState(() {
      _x1 = _defaultX1;
      _x2 = _defaultX2;
      _x3 = _defaultX3;
      _x4 = _defaultX4;
      _x1Ctrl.text = _defaultX1.toString();
      _x2Ctrl.text = _defaultX2.toString();
      _x1Error = null;
      _x2Error = null;
    });
  }

  int? _parseStrictInteger(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return null;
    return int.tryParse(trimmed);
  }

  void _onX1Changed(String raw) {
    final parsed = _parseStrictInteger(raw);
    if (parsed == null) {
      setState(() {
        _x1Error = 'Isi bilangan bulat 0–150 (tanpa desimal).';
      });
      return;
    }
    if (parsed < 0 || parsed > 150) {
      setState(() {
        _x1Error = 'Rentang valid: 0–150 pcs.';
      });
      return;
    }
    setState(() {
      _x1 = parsed;
      _x1Error = null;
    });
  }

  void _onX2Changed(String raw) {
    final parsed = _parseStrictInteger(raw);
    if (parsed == null) {
      setState(() {
        _x2Error = 'Isi bilangan bulat 0–600 (tanpa desimal).';
      });
      return;
    }
    if (parsed < 0 || parsed > 600) {
      setState(() {
        _x2Error = 'Rentang valid: 0–600 pcs/bln.';
      });
      return;
    }
    setState(() {
      _x2 = parsed;
      _x2Error = null;
    });
  }

  Future<void> _calculate() async {
    FocusScope.of(context).unfocus();
    final x1Parsed = _parseStrictInteger(_x1Ctrl.text);
    final x2Parsed = _parseStrictInteger(_x2Ctrl.text);

    String? e1;
    String? e2;
    if (x1Parsed == null || x1Parsed < 0 || x1Parsed > 150) {
      e1 = 'Masukkan bilangan bulat 0–150 pcs.';
    }
    if (x2Parsed == null || x2Parsed < 0 || x2Parsed > 600) {
      e2 = 'Masukkan bilangan bulat 0–600 pcs/bln.';
    }

    if (e1 != null || e2 != null) {
      setState(() {
        _x1Error = e1;
        _x2Error = e2;
      });
      return;
    }

    final result = widget.engine.infer({
      'X1': x1Parsed,
      'X2': x2Parsed,
      'X3': _x3,
      'X4': _x4,
    });

    if (!result.ok) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: BrandColors.error),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  result.errorCode == errZeroAlpha
                      ? 'Perhitungan Tidak Dapat Dilanjutkan'
                      : 'Input Tidak Valid',
                ),
              ),
            ],
          ),
          content: Text(
            '${result.errorMessage ?? 'Terjadi kesalahan perhitungan.'}\n\nKode: ${result.errorCode ?? 'UNKNOWN'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      return;
    }

    if (!mounted) return;
    await _showResultSheet(result);
  }

  Future<void> _showResultSheet(InferenceResult result) {
    final noteCtrl = TextEditingController();
    final score = result.zScore!;
    final categoryId = result.categoryId!;
    final visual = CategoryVisual.fromId(categoryId);
    final sumAlpha = result.sumAlpha;
    final x1 = result.inputs['X1']! as int;
    final x2 = result.inputs['X2']! as int;
    final x3 = result.inputs['X3']! as int;
    final x4 = result.inputs['X4']! as int;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: BrandColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: BrandColors.border),
      ),
      builder: (sheetCtx) {
        var saving = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Sheet handle + single close control (`× Tutup`)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Hasil Evaluasi',
                              style: Theme.of(ctx).textTheme.titleMedium,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                            icon: const Icon(Icons.close_rounded, size: 18),
                            label: const Text('Tutup'),
                            style: TextButton.styleFrom(
                              foregroundColor: BrandColors.textSecondary,
                              minimumSize: const Size(48, 48),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 1, color: BrandColors.border),
                      const SizedBox(height: 16),

                      // Hero score + semantic badge
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Skor Urgensi',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: BrandColors.textSecondary,
                                ),
                              ),
                              Text(
                                formatIdDecimal(score),
                                style: monoStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w700,
                                  color: visual.color,
                                  letterSpacing: -0.8,
                                ),
                              ),
                            ],
                          ),
                          CategoryBadge(categoryId: categoryId),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        visual.shortAdvice,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: BrandColors.onBackground,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 0–100 horizontal cutoff ruler at 35 / 65
                      CutoffRuler(score: score, categoryId: categoryId),
                      const SizedBox(height: 14),

                      // Confidence & conditional #F5B841 low-alpha slot
                      if (result.isLowAlpha)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: BrandColors.warningContainer,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: BrandColors.warningBorder),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: BrandColors.warning,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Data jarang (Σα = ${formatIdDecimal(sumAlpha)} < 0,50) — cek stok fisik dulu sebelum mengambil keputusan.',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: BrandColors.warning,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: BrandColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: BrandColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_outlined,
                                size: 18,
                                color: BrandColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Keyakinan data: Tinggi (Σα = ${formatIdDecimal(sumAlpha)})',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: BrandColors.onBackground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),

                      // Collapsed optional "Kenapa skor ini?" drawer
                      Theme(
                        data: Theme.of(ctx).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: Material(
                          color: BrandColors.surfaceElevated,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: BrandColors.border),
                          ),
                          child: ExpansionTile(
                            initiallyExpanded: false,
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 0,
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              12,
                              0,
                              12,
                              12,
                            ),
                            title: const Text(
                              'Kenapa skor ini?',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: BrandColors.onBackground,
                              ),
                            ),
                            subtitle: const Text(
                              'Ringkasan aturan aktif dalam bahasa sederhana',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: BrandColors.textSecondary,
                              ),
                            ),
                            children: [
                              Text(
                                'Skor dihitung dari ${result.triggeredRuleCount} aturan aktif '
                                '(${result.empiricalRuleCount} didukung data latih dan '
                                '${result.calibratedRuleCount} terkalibrasi). '
                                'Batas keputusan: 0–34,99 Tunda Beli · 35–65 Pertimbangkan · '
                                'di atas 65 Beli Bal.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: BrandColors.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Parameter summary ((X1)–(X4) only, zero CAT_05)
                      const Text(
                        'Ringkasan Parameter (X1)–(X4)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: BrandColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _ParamChip(label: 'X1 Stok', value: '$x1 pcs'),
                          _ParamChip(label: 'X2 Terjual', value: '$x2 pcs/bln'),
                          _ParamChip(
                            label: 'X3 Tren',
                            value: '$x3 (${widget.engine.x3BandLabel(x3)})',
                          ),
                          _ParamChip(label: 'X4 Momentum', value: _x4Label(x4)),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Optional note
                      TextField(
                        controller: noteCtrl,
                        maxLength: 120,
                        decoration: const InputDecoration(
                          labelText: 'Catatan (opsional)',
                          hintText: 'Mis. cek ulang rak gudang belakang',
                          counterStyle: TextStyle(
                            fontSize: 11,
                            color: BrandColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Primary Save action
                      FilledButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                setSheetState(() => saving = true);
                                final record = EvaluationRecord(
                                  createdAtIso: DateTime.now().toUtc().toIso8601String(),
                                  x1SisaStok: x1,
                                  x2Terjual: x2,
                                  x3CuacaTren: x3,
                                  x4Momentum: x4,
                                  zScore: score,
                                  categoryId: categoryId,
                                  sumAlpha: sumAlpha,
                                  lowAlphaFlag: result.isLowAlpha,
                                  rulePackTag: widget.engine.releaseTag,
                                  note: noteCtrl.text.trim(),
                                );
                                await widget.onSaveEvaluation(record);
                                if (sheetCtx.mounted) {
                                  Navigator.of(sheetCtx).pop();
                                }
                              },
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: const Text('Simpan ke Riwayat'),
                        style: FilledButton.styleFrom(
                          backgroundColor: BrandColors.primary,
                          foregroundColor: BrandColors.onPrimary,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _x4Label(int v) {
    switch (v) {
      case 1:
        return 'Sepi (1)';
      case 2:
        return 'Normal (2)';
      case 3:
        return 'Ramai (3)';
      default:
        return v.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final x3Band = widget.engine.x3BandLabel(_x3);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand header + DEC-15 domain scope subtitle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const RestockLogoMark(size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Restock Urgency',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const Text(
                            'Kalkulator Urgensi · Offline-First',
                            style: TextStyle(
                              fontSize: 12,
                              color: BrandColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Khusus stok pakaian & bal thrift (pcs / pcs/bln).',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: BrandColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: BrandColors.border),

                // Band X1 — Sisa Stok
                _InputBand(
                  title: 'Sisa Stok',
                  rangeLabel: '0–150 pcs',
                  trailing: SizedBox(
                    width: 96,
                    child: TextField(
                      controller: _x1Ctrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                      ],
                      textAlign: TextAlign.right,
                      style: monoStyle(fontSize: 15),
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      onChanged: _onX1Changed,
                    ),
                  ),
                  errorText: _x1Error,
                  child: Slider(
                    value: _x1.toDouble(),
                    min: 0,
                    max: 150,
                    divisions: 150,
                    label: '$_x1 pcs',
                    onChanged: (v) {
                      final next = v.round();
                      setState(() {
                        _x1 = next;
                        _x1Ctrl.text = next.toString();
                        _x1Error = null;
                      });
                    },
                  ),
                ),
                const Divider(height: 1, color: BrandColors.border),

                // Band X2 — Barang Terjual
                _InputBand(
                  title: 'Barang Terjual',
                  rangeLabel: '0–600 pcs/bln',
                  trailing: SizedBox(
                    width: 96,
                    child: TextField(
                      controller: _x2Ctrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                      ],
                      textAlign: TextAlign.right,
                      style: monoStyle(fontSize: 15),
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      onChanged: _onX2Changed,
                    ),
                  ),
                  errorText: _x2Error,
                  child: Slider(
                    value: _x2.toDouble(),
                    min: 0,
                    max: 600,
                    divisions: 600,
                    label: '$_x2 pcs/bln',
                    onChanged: (v) {
                      final next = v.round();
                      setState(() {
                        _x2 = next;
                        _x2Ctrl.text = next.toString();
                        _x2Error = null;
                      });
                    },
                  ),
                ),
                const Divider(height: 1, color: BrandColors.border),

                // Band X3 — Cuaca, Tren & Permintaan (with fuzzy-band helper label)
                _InputBand(
                  title: 'Cuaca, Tren & Permintaan',
                  rangeLabel: 'Zona: $x3Band',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StepperButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Kurangi X3',
                        onTap: _x3 > 1
                            ? () => setState(() => _x3 -= 1)
                            : null,
                      ),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '$_x3',
                          textAlign: TextAlign.center,
                          style: monoStyle(fontSize: 17),
                        ),
                      ),
                      _StepperButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Tambah X3',
                        onTap: _x3 < 10
                            ? () => setState(() => _x3 += 1)
                            : null,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Slider(
                        value: _x3.toDouble(),
                        min: 1,
                        max: 10,
                        divisions: 9,
                        label: '$_x3 ($x3Band)',
                        onChanged: (v) => setState(() => _x3 = v.round()),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '1 · Sepi',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: BrandColors.textSecondary,
                                ),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                '6 · Normal',
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: BrandColors.textSecondary,
                                ),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                '10 · Ramai',
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: BrandColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: BrandColors.border),

                // Band X4 — Momentum Bulan
                _InputBand(
                  title: 'Momentum Bulan',
                  rangeLabel: 'Pilih 1 dari 3 kondisi',
                  child: Row(
                    children: [
                      for (var opt = 1; opt <= 3; opt++) ...[
                        if (opt > 1) const SizedBox(width: 8),
                        Expanded(
                          child: _MomentumButton(
                            label: _x4Label(opt),
                            selected: _x4 == opt,
                            onTap: () => setState(() => _x4 = opt),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1, color: BrandColors.border),
                const SizedBox(height: 12),
                const Text(
                  'Hanya bilangan bulat yang diterima. Rekomendasi bersifat non-finansial.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: BrandColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Sticky reachable CTA bar (replaces 3-stop slider per DEC-17)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: BrandColors.background,
            border: Border(top: BorderSide(color: BrandColors.border)),
          ),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: BrandColors.onBackground,
                  side: const BorderSide(color: BrandColors.border),
                  minimumSize: const Size(88, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _calculate,
                  icon: const Icon(Icons.calculate_outlined, size: 19),
                  label: const Text('Hitung Urgensi'),
                  style: FilledButton.styleFrom(
                    backgroundColor: BrandColors.primary,
                    foregroundColor: BrandColors.onPrimary,
                    minimumSize: const Size.fromHeight(48),
                    textStyle: const TextStyle(
                      fontFamily: 'Commissioner',
                      fontFamilyFallback: ['sans-serif'],
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InputBand extends StatelessWidget {
  const _InputBand({
    required this.title,
    required this.rangeLabel,
    this.trailing,
    this.errorText,
    required this.child,
  });

  final String title;
  final String rangeLabel;
  final Widget? trailing;
  final String? errorText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: BrandColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rangeLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: BrandColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 8),
          child,
          if (errorText != null) ...[
            const SizedBox(height: 4),
            Text(
              errorText!,
              style: const TextStyle(
                fontSize: 12,
                color: BrandColors.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      style: IconButton.styleFrom(
        backgroundColor: BrandColors.surfaceElevated,
        foregroundColor: BrandColors.onBackground,
        disabledForegroundColor: BrandColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: BrandColors.border),
        ),
      ),
    );
  }
}

class _MomentumButton extends StatelessWidget {
  const _MomentumButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: const Cubic(0.2, 0, 0, 1),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? BrandColors.primary : BrandColors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? BrandColors.primary : BrandColors.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? BrandColors.onPrimary : BrandColors.onBackground,
          ),
        ),
      ),
    );
  }
}

class _ParamChip extends StatelessWidget {
  const _ParamChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: BrandColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: BrandColors.border),
      ),
      child: Text(
        '$label: $value',
        style: monoStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: BrandColors.onBackground,
        ),
      ),
    );
  }
}
