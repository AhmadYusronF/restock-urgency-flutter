# Restock Urgency — Flutter

Klien Android *offline-first* untuk mesin inferensi fuzzy Takagi-Sugeno Orde Nol **Restock Urgency Decision Support** (`v2.0.0`). Bagian dari ekosistem tiga repositori yang berpusat pada halaman utama **`restock-urgency`** dan diverifikasi terhadap lab Python referensi **`restock-urgency-streamlit`**.

**Paket Aturan:** `v2.0.0` · **Min Android:** `10+ (API 29)` · **Dart SDK:** `^3.14.3` · **Penyimpanan:** SQLite Lokal (`sqflite`)

## Ekosistem

| Platform | Repositori | Peran |
| --- | --- | --- |
| **Halaman Utama (Landing Hub)** | `restock-urgency` | Etalase publik utama, panduan `S04`, halaman Ketentuan Layanan & Privasi |
| **Lab Streamlit** | `restock-urgency-streamlit` | Mesin Python referensi, evaluasi `33:15` & vektor paritas *golden* |
| **APK Android** *(repo ini)* | `restock-urgency-flutter` | Kalkulator toko *offline-first* dengan riwayat SQLite lokal |

## Fitur

* **`Kalkulator` Offline-first:** Empat input bilangan bulat (`X1` Sisa Stok `0–150 pcs`, `X2` Barang Terjual `0–600 pcs/bln`, `X3` Cuaca/Tren `1–10`, `X4` Momentum Bulan `1–3`) yang dikhususkan untuk *restock* pakaian dan bal *thrift* (`pcs` / `pcs/bln`).
* **Lembar hasil transparan:** Menampilkan skor urgensi kontinu (`0–100`), lencana keputusan (`< 35` **Tunda Beli**, `35–65` **Pertimbangkan**, `> 65` **Beli Bal**), penggaris batas (*cutoff ruler*), banner peringatan *low-alpha*, dan rincian aturan yang dapat diperluas.
* **`Riwayat Lokal`:** Menyimpan evaluasi secara *offline* di SQLite (`sqflite`) dengan *chip* filter kategori serta fitur impor/ekspor CSV.
* **Integritas aturan (`Tentang`):** Menyertakan paket aturan `v2.0.0` yang disematkan dan memverifikasi *checksum* `SHA-256` langsung di perangkat menggunakan `crypto`.

## Paritas & Paket Aturan Tersemat (`v2.0.0`)

`assets/rules/SHA256SUMS.txt` cocok dengan `restock-urgency-streamlit` secara *byte-for-byte* (target paritas: **kecocokan kategori `15/15`** dan **`|Z_dart − Z_py| ≤ 0.05`**):

```text
# release_tag: v2.0.0
c41979426cc9b25f24869ade84604af6bf0d9fcfa3226071070d595c8e3e7763  rules_sugeno_v2.json
0734ab82dae7a6e04b267e0962ec3cd87c797b68f6e03b30f2eb7d0d0f409148  test_vectors_v2.json
0999091822d7c317a9b33b527a63e4ffffd4dd7a12b3bc18a9d23136811c686e  rule_base_81_v2.csv
86d37001262d0f9b0707aae436febd902a9228bb982d529c55074aefe2fede88  test_predictions_v2.csv
87a6cccccfbeba7926ddca455f69d2ac57e865ecbd5a292bd9bc32aabb69db08  rule_support_audit.csv

```

## Dependensi & Persyaratan

* **Perangkat minimum:** Android `10+` (API 29)
* **Dart SDK:** `^3.14.3`
* **Paket utama:** `sqflite`, `path`, `crypto`, `material_ui`, `cupertino_icons` (`sqflite_common_ffi` untuk pengujian unit di desktop)

## Pengembangan Lokal & Build

```bash
flutter pub get
flutter test
flutter build apk --release

```

Setelah proses *build* selesai, hitung *checksum* APK sebelum melampirkannya ke GitHub Release (`v2.0.0`):

```powershell
# Windows PowerShell
Get-FileHash build\app\outputs\flutter-apk\app-release.apk -Algorithm SHA256

```

## Struktur Repositori

```text
.
├── assets/
│   ├── logo.svg
│   └── rules/
│       ├── rules_sugeno_v2.json
│       ├── test_vectors_v2.json
│       └── SHA256SUMS.txt
├── lib/
│   ├── core/                  # Mesin fuzzy, tema & utilitas integritas
│   ├── data/                  # Database SQLite & layanan CSV
│   ├── screens/               # Kalkulator, Riwayat Lokal, Tentang
│   ├── widgets/               # Komponen UI yang dapat digunakan kembali & modal hasil
│   └── main.dart
├── test/                      # Pengujian paritas Dart & widget
└── pubspec.yaml

```

## Ruang Lingkup, Batasan & Privasi

* **Konteks tugas kuliah:** Dibangun sebagai proyek akademik (*Tugas Mata Kuliah Kecerdasan Komputasi*).
* **Offline & privat sejak awal:** Riwayat evaluasi tetap tersimpan secara lokal di perangkat (SQLite) tanpa *backend* atau pelacakan analitik.
* **Hanya rekomendasi:** Dirancang untuk *restock* pakaian dan bal *thrift* (`pcs` / `pcs/bln`) — tidak mencakup perhitungan keuangan/anggaran maupun barang yang mudah rusak.
* **Anonim:** Tidak ada nama bisnis, penanda wilayah, atau data pemasok yang disertakan.

## Penulis & Lisensi

Dikelola oleh **Ahmad Yusron Fadil**.

Dilisensikan di bawah Lisensi MIT