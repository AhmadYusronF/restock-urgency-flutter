import 'package:flutter/material.dart';

import '../core/brand_tokens.dart';
import '../core/sugeno_engine.dart';
import '../widgets/shared_widgets.dart';

/// Screen 3 — `Tentang` (replaces `Lembar Legal` per DEC-17).
class AboutScreen extends StatelessWidget {
  const AboutScreen({
    super.key,
    required this.engine,
    required this.checksumReport,
  });

  final SugenoEngine engine;
  final ChecksumReport checksumReport;

  @override
  Widget build(BuildContext context) {
    final coverage = engine.coverageMetadata;
    final totalRules = coverage['total_rules'] ?? engine.totalRules;
    final triggered = coverage['triggered_rules_train'] ?? '-';
    final lowAlpha = coverage['low_alpha_rules_train'] ?? '-';
    final empirical = coverage['empirical_flag_rules'] ?? '-';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const RestockLogoMark(size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tentang',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const Text(
                      'Draf edukasi — bukan nasihat hukum',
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
          const SizedBox(height: 16),

          // Card 1: Status Aplikasi & Batasan (DEC-15)
          const _InfoCard(
            icon: Icons.checkroom_outlined,
            title: 'Status Aplikasi & Batasan',
            body:
                'Restock Urgency adalah alat bantu keputusan edukatif berbasis Logika Fuzzy Takagi-Sugeno Orde-Nol yang berjalan sepenuhnya offline. '
                'Model hanya dikhususkan untuk stok pakaian/thrift dalam sistem bal (satuan pcs & pcs/bln), bukan komoditas mudah rusak. '
                'Aplikasi tidak menghitung harga beli, modal, margin, atau saran finansial.',
          ),
          const SizedBox(height: 12),

          // Card 2: Kategori & Peringatan
          _InfoCard(
            icon: Icons.analytics_outlined,
            title: 'Kategori & Peringatan Data Jarang',
            body:
                'Batas skor: 0–34,99 (Tunda Beli), 35–65 (Pertimbangkan), dan di atas 65 (Beli Bal). '
                'Jika total kekuatan aktivasi aturan Σα < 0,50, aplikasi menampilkan banner peringatan kuning agar stok fisik dicek manual terlebih dahulu.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                const Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    CategoryBadge(categoryId: 'tunda_beli', compact: true),
                    CategoryBadge(categoryId: 'pertimbangkan', compact: true),
                    CategoryBadge(categoryId: 'beli_bal', compact: true),
                  ],
                ),
                const SizedBox(height: 10),
                _QuietAccordion(
                  title: 'Lihat Batas Input Valid',
                  body:
                      '• X1 Sisa Stok: bilangan bulat 0–150 pcs\n'
                      '• X2 Barang Terjual: bilangan bulat 0–600 pcs/bln\n'
                      '• X3 Cuaca, Tren & Permintaan: bilangan bulat 1–10\n'
                      '• X4 Momentum Bulan: bilangan bulat 1–3\n\n'
                      'Cakupan basis aturan (${engine.releaseTag}): $triggered/$totalRules aturan aktif pada data latih ($lowAlpha dengan Σα < 0,50), $empirical aturan berlabel empiris.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 3: Privasi & Legal (offline SQLite, zero CAT_05)
          const _InfoCard(
            icon: Icons.shield_outlined,
            title: 'Privasi & Legal',
            body:
                'Semua riwayat evaluasi disimpan lokal di database SQLite pada perangkat Anda tanpa akun, tanpa cloud, dan tanpa pelacakan. '
                'Model dirujuk dari sampel anonim 48 data, 8 kategori untuk keperluan akademik.',
            child: Column(
              children: [
                SizedBox(height: 10),
                _QuietAccordion(
                  title: 'Syarat Penggunaan (ToS)',
                  body:
                      'Aplikasi ini disediakan sebagai proyek mata kuliah untuk tujuan pembelajaran. '
                      'Pengguna bertanggung jawab penuh atas keputusan operasional stok nyata. '
                      'Tidak ada jaminan akurasi komersial maupun finansial.',
                ),
                SizedBox(height: 8),
                _QuietAccordion(
                  title: 'Kebijakan Privasi',
                  body:
                      'Aplikasi tidak mengumpulkan, mengirim, atau membagikan data pribadi ke pihak ketiga. '
                      'Ekspor CSV dibuat atas perintah pengguna dan dapat dihapus kapan saja melalui menu Riwayat Lokal.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 4: Info Versi
          _InfoCard(
            icon: Icons.info_outline_rounded,
            title: 'Info Versi',
            child: Column(
              children: [
                const _MetaRow(label: 'Versi Aplikasi', value: '1.0.0'),
                const Divider(height: 16, color: BrandColors.border),
                const _MetaRow(
                  label: 'Minimal Perangkat',
                  value: 'Android 10+ (API 29)',
                ),
                const Divider(height: 16, color: BrandColors.border),
                _MetaRow(
                  label: 'Versi Aturan',
                  value: engine.releaseTag,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    this.body,
    this.child,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BrandColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BrandColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: BrandColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: BrandColors.onBackground,
                  ),
                ),
              ),
            ],
          ),
          if (body != null) ...[
            const SizedBox(height: 8),
            Text(
              body!,
              style: const TextStyle(
                fontSize: 13,
                color: BrandColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
          if (child != null) ...[
            if (body == null) const SizedBox(height: 10),
            child!,
          ],
        ],
      ),
    );
  }
}

class _QuietAccordion extends StatelessWidget {
  const _QuietAccordion({
    required this.title,
    this.subtitle,
    required this.body,
  });

  final String title;
  final String? subtitle;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Material(
        color: BrandColors.surfaceElevated,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: BrandColors.border),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: BrandColors.onBackground,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: BrandColors.warning,
                  ),
                )
              : null,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                body,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: BrandColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
    this.valueColor = BrandColors.onBackground,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: BrandColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: monoStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
