# Mini ERP Toko Kecil

Proyek mata kuliah Framework Aplikasi Berorientasi Objek. Satu operator toko memakai aplikasi Flutter di Android untuk mencatat barang masuk dan penjualan, lalu memeriksa sisa stok dan riwayat transaksi.

**Status proyek** · Draf perencanaan.

## Alur demo MVP

1. Tambahkan Kopi Bubuk dengan SKU `KOPI-01` dan harga Rp12.000.
2. Catat 10 unit barang masuk. Ringkasan menampilkan stok 10 unit.
3. Jual 3 unit dengan total Rp36.000. Stok menjadi 7 unit dan transaksi tercatat di riwayat.
4. Coba jual 8 unit. Aplikasi menampilkan pesan stok kurang. Stok tetap 7 unit dan riwayat tetap berisi satu transaksi.
5. Tutup lalu buka kembali aplikasi. Stok dan riwayat tetap tersedia.

## Dokumen proyek

| Dokumen | Isi |
| --- | --- |
| [PRD](docs/prd.md) | Pengguna, scope, aturan bisnis, dan kriteria penerimaan |
| [Desain](docs/desain.md) | Alur layar, arsitektur Flutter, tech stack, dan ERD |
| [Rencana pengujian](docs/pengujian.md) | Draf Function Point, pemeriksaan Understand 2.6, dan skenario uji Flutter |
| [Roadmap dan alur GitHub](docs/roadmap.md) | Milestone, backlog issue, dan cara mencatat progres |
| [Panduan agen](AGENTS.md) | Rujukan kerja untuk coding agent di repo |

## Prioritas sebelum implementasi

Bahas alur demo dan kriteria penerimaan untuk mengunci MVP. Cek kesesuaian dengan rubrik dan kompatibilitas Understand 2.6 terhadap Dart sejak awal. Siapkan Flutter Android dan gunakan dokumen ini sebagai commit pertama. Langkah per tahap ada di [roadmap](docs/roadmap.md).
