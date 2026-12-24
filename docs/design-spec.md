# Design Spec — `Flutter-Repo` (Dir F3: Tactile Back-Room Instrument)

- **Product Name (`DEC-20`):** `Restock Urgency`
- **Platform Floor (`DEC-14`):** `minSdk: 29` (`Minimal Perangkat: Android 10+`), forward-compatible via current stable `targetSdk`. Test envelope: `360 dp` minimum width, `1.0x–1.3x` system font scale, offline-first.
- **Visual Tokens:** See `docs/brand-design.md`

## 1. Visual Direction (`DEC-22` — Dir F3)
- Matte charcoal `#151613` ground optimized for dim back-room/warehouse lighting.
- **Flattened hairline-separated input bands** (avoid bulky nested `20px` card-in-card depth so controls breathe at `360 dp` / `1.3x`).
- Semantic badge grammar (always paired with icon + Bahasa Indonesia text):
  - **`Tunda Beli`:** `#929587` slate + pause icon
  - **`Pertimbangkan`:** `#F5B841` amber + scale/alert icon
  - **`Beli Bal`:** `#B5CC45` lime + check/bag icon

## 2. Three-Tab Floating Pill Navigation
1. **`Kalkulator`** (active `#B5CC45` pill with `#151613` ink)
2. **`Riwayat`** (history icon)
3. **`Tentang`** (info / shield-check icon — replaces `Lembar Legal`, no gavel icon)

### Screen 1 — `Kalkulator Urgensi`
- Header + quiet `DEC-15` scope subtitle: *Khusus stok pakaian/thrift sistem bal non-perishable (`pcs` & `pcs/bln`) — bukan barang mudah rusak seperti buah/makanan.*
- `Sisa Stok` (`X1`): slider + integer input (`0–150 pcs`).
- `Barang Terjual` (`X2`): slider + integer input (`0–600 pcs/bln`).
- `Cuaca, Tren & Permintaan` (`X3`): `1–10` selector with explicit fuzzy-band helper label (`Sepi` / `Normal` / `Ramai`).
- `Momentum Bulan` (`X4`): 3-option segmented control (`Sepi (1)` / `Normal (2)` / `Ramai (3)`).
- **Sticky Reachable CTA** (replaces 3-stop slider per `DEC-17`; hidden on `Riwayat` & `Tentang`): `#B5CC45` **`Hitung Urgensi`** + compact **`Reset`** button.
- **Result Modal (Bottom Sheet):**
  - Single close control (`× Tutup`).
  - Hero score (`Crimson Pro` / `Spline Sans Mono`, Indonesian decimal comma, e.g., `69,81`) + semantic category badge.
  - **`0–100` Horizontal Cutoff Ruler:** `1px` ruler with ticks at **`35`** and **`65`** + `#B5CC45` pointer showing margin to next category.
  - **Confidence & Low-Alpha Slot:** Plain-language line (*"Keyakinan data: Tinggi"*) vs. conditional **`#F5B841`** amber banner (*"Data jarang (`Σα < 0,50`) — cek stok fisik dulu"*).
  - Collapsed optional **`Kenapa skor ini?`** drawer (contributing rule count in plain Bahasa Indonesia; no raw weights or `CAT_05`).
  - Parameter summary (`X1`–`X4`, zero `CAT_05`), optional `Catatan (opsional)`, and **`Simpan ke Riwayat`**.

### Screen 2 — `Riwayat Lokal`
- Top disclosure banner: *Tugas mata kuliah · Rekomendasi non-finansial · Tersimpan lokal* (no `CAT_05`).
- Toolbar: record count + **`Ekspor / Impor CSV`** + **`Hapus Semua`** (with confirmation dialog).
- Horizontally scrollable filter chips with trailing padding: `Semua`, `Beli Bal`, `Pertimbangkan`, `Tunda Beli`.
- Record cards: timestamp, score (`69,81`), semantic badge, delete icon, compact `X1–X4`, optional `Catatan`. Calm empty state.

### Screen 3 — `Tentang`
- Header: `Tentang` + *Tugas mata kuliah · Rekomendasi non-finansial*.
- Card 1: Status Aplikasi & Batasan (`DEC-15` clothing/thrift-bale scope).
- Card 2: Kategori & Peringatan (`Σα < 0,5` explanation + collapsible `Lihat Batas Input Valid`).
- Card 3: Privasi & Legal (offline SQLite summary referencing *sampel anonim 48 data, 8 kategori* — never hard-codes `CAT_05` alone + collapsible `Syarat Penggunaan (ToS)` & `Kebijakan Privasi` accordions labeled *draf edukasi — bukan nasihat hukum*).
- Card 4: Info Versi (`Versi Aplikasi`, **`Minimal Perangkat: Android 10+`**, **`Versi Aturan: v1.0.0`**).

## 3. SQLite, CSV & Error Contracts
- **Table `evaluations`:** `id`, `created_at_iso`, `x1_sisa_stok` (`0–150`), `x2_terjual` (`0–600`), `x3_cuaca_tren` (`1–10`), `x4_momentum` (`1–3`), `z_score` (`0.0–100.0`), `category_id` (`tunda_beli`/`pertimbangkan`/`beli_bal`), `sum_alpha` (`> 0.0`), `low_alpha_flag` (`0`/`1`), `rule_pack_tag`, `note`. Index on `created_at_iso DESC`.
- **CSV Export/Import:** Exact columns (excluding `id`); reject decimals/out-of-range/invalid columns inside a SQLite transaction (`ERR_CSV_SCHEMA`); neutralize leading `=`, `+`, `-`, `@` on CSV export of `note`.
- **Runtime Errors:** `ERR_INVALID_INPUT` (inline), `ERR_ZERO_ALPHA` (structured dialog — never silent fallback).

## 4. Visual QA Checklist
- Android 10+ emulator at `360 dp` min width, `1.0x` and `1.3x` font scale, and offline mode.
- Zero overflow, `48dp+` touch targets, reachable `Hitung Urgensi` + `Reset`, crisp `0–100` ruler ticks, zero `CAT_05` on live user views.
