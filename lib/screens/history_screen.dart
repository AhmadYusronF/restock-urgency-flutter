import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/brand_tokens.dart';
import '../data/evaluation_db.dart';
import '../data/evaluation_record.dart';
import '../widgets/shared_widgets.dart';

/// Screen 2 — `Riwayat Lokal` (DEC-17 / DEC-22 Dir F3).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.records,
    required this.db,
    required this.onChanged,
  });

  final List<EvaluationRecord> records;
  final EvaluationDb db;
  final Future<void> Function() onChanged;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  /// `null` means `Semua`.
  String? _selectedFilter;

  List<EvaluationRecord> get _filteredRecords {
    if (_selectedFilter == null) return widget.records;
    return widget.records
        .where((r) => r.categoryId == _selectedFilter)
        .toList();
  }

  Future<void> _confirmDeleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Riwayat?'),
        content: Text(
          'Semua ${widget.records.length} catatan evaluasi lokal akan dihapus permanen dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: BrandColors.error,
              foregroundColor: BrandColors.background,
            ),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.db.deleteAll();
      await widget.onChanged();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua riwayat lokal telah dihapus.')),
      );
    }
  }

  Future<void> _deleteOne(EvaluationRecord record) async {
    if (record.id == null) return;
    await widget.db.deleteById(record.id!);
    await widget.onChanged();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Catatan dihapus.')));
  }

  Future<void> _openCsvModal() async {
    final csvExport = await widget.db.exportCsv();
    if (!mounted) return;
    final importCtrl = TextEditingController();
    String? importError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: BrandColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: BrandColors.border),
      ),
      builder: (sheetCtx) => StatefulBuilder(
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ekspor / Impor CSV',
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
                    const SizedBox(height: 12),
                    const Text(
                      'Ekspor Aman (Formula-Safe)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: BrandColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Catatan yang diawali =, +, -, atau @ otomatis dinetralkan dengan tanda petik tunggal.',
                      style: TextStyle(
                        fontSize: 12,
                        color: BrandColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 120),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: BrandColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: BrandColors.border),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          csvExport,
                          style: monoStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: BrandColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: csvExport));
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('CSV disalin ke papan klip.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Salin CSV Ekspor'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(color: BrandColors.border),
                        foregroundColor: BrandColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: BrandColors.border),
                    const SizedBox(height: 12),
                    const Text(
                      'Impor CSV (Transaksional)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: BrandColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tempel isi CSV dengan 11 kolom sesuai format ekspor. Jika ada 1 baris tidak valid (ERR_CSV_SCHEMA), seluruh impor dibatalkan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: BrandColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: importCtrl,
                      maxLines: 5,
                      style: monoStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                      ),
                      decoration: InputDecoration(
                        hintText: 'created_at_iso,x1_sisa_stok,...',
                        errorText: importError,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: () async {
                        final res = await widget.db.importCsv(importCtrl.text);
                        if (!res.ok) {
                          setSheetState(() {
                            importError =
                                '${res.errorCode ?? 'ERR_CSV_SCHEMA'}: ${res.errorMessage}';
                          });
                          return;
                        }
                        await widget.onChanged();
                        if (sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop();
                        }
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Berhasil mengimpor ${res.importedCount} baris CSV.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Validasi & Impor CSV'),
                      style: FilledButton.styleFrom(
                        backgroundColor: BrandColors.primary,
                        foregroundColor: BrandColors.onPrimary,
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredRecords;
    const filters = [
      (id: null, label: 'Semua'),
      (id: 'beli_bal', label: 'Beli Bal'),
      (id: 'pertimbangkan', label: 'Pertimbangkan'),
      (id: 'tunda_beli', label: 'Tunda Beli'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Riwayat Lokal',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const SizedBox(height: 12),

              // Toolbar: count + CSV + Hapus Semua
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Text(
                    '${widget.records.length} catatan',
                    style: monoStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: BrandColors.textSecondary,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _openCsvModal,
                        icon: const Icon(Icons.import_export_rounded, size: 17),
                        label: const Text('CSV'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: BrandColors.onBackground,
                          side: const BorderSide(color: BrandColors.border),
                          minimumSize: const Size(48, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: widget.records.isEmpty
                            ? null
                            : _confirmDeleteAll,
                        icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                        label: const Text('Hapus Semua'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: BrandColors.error,
                          disabledForegroundColor: BrandColors.textSecondary,
                          disabledIconColor: BrandColors.textSecondary,
                          side: BorderSide(
                            color: widget.records.isEmpty
                                ? BrandColors.border
                                : BrandColors.errorBorder,
                          ),
                          minimumSize: const Size(48, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Horizontally scrollable filter chips with trailing padding
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 24, 8),
          child: Row(
            children: [
              for (var i = 0; i < filters.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(filters[i].label),
                  selected: _selectedFilter == filters[i].id,
                  onSelected: (_) {
                    setState(() => _selectedFilter = filters[i].id);
                  },
                  selectedColor: BrandColors.primary,
                  backgroundColor: BrandColors.surface,
                  side: BorderSide(
                    color: _selectedFilter == filters[i].id
                        ? BrandColors.primary
                        : BrandColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _selectedFilter == filters[i].id
                        ? BrandColors.onPrimary
                        : BrandColors.onBackground,
                  ),
                  showCheckmark: false,
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1, color: BrandColors.border),

        // Record list or calm empty state
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 40,
                          color: BrandColors.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.records.isEmpty
                              ? 'Belum ada riwayat evaluasi'
                              : 'Tidak ada catatan pada filter ini',
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.records.isEmpty
                              ? 'Simpan hasil dari tab Kalkulator untuk meninjaunya kembali secara offline.'
                              : 'Pilih chip filter lain untuk melihat catatan tersimpan.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: BrandColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (ctx, idx) {
                    final r = visible[idx];
                    final visual = CategoryVisual.fromId(r.categoryId);
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BrandColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: BrandColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  formatCompactTimestamp(r.createdAtIso),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: BrandColors.textSecondary,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus catatan',
                                onPressed: () => _deleteOne(r),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 19,
                                  color: BrandColors.textSecondary,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 40,
                                  minHeight: 40,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                formatIdDecimal(r.zScore),
                                style: monoStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: visual.color,
                                ),
                              ),
                              const SizedBox(width: 10),
                              CategoryBadge(
                                categoryId: r.categoryId,
                                compact: true,
                              ),
                              if (r.lowAlphaFlag) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 17,
                                  color: BrandColors.warning,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'X1:${r.x1SisaStok} · X2:${r.x2Terjual} · X3:${r.x3CuacaTren} · X4:${r.x4Momentum}',
                            style: monoStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: BrandColors.textSecondary,
                            ),
                          ),
                          if (r.note.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              r.note,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: BrandColors.onBackground,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
