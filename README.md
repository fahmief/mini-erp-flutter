# Mini ERP Toko Kecil

Proyek mata kuliah Framework Aplikasi Berorientasi Objek. Satu operator toko memakai aplikasi Flutter di Android untuk mencatat barang masuk dan penjualan, lalu memeriksa sisa stok dan riwayat transaksi.

**Status proyek** · Tahap persediaan awal. Produk dapat ditambah, dicari, dan diubah. Penerimaan barang dan sisa stok tersimpan di SQLite. Penjualan dan riwayat masuk tahap berikutnya.

## Menjalankan aplikasi

Gunakan Flutter 3.50.2, Android SDK Platform 36, dan Android NDK 28.2.13676358. Jalankan perintah berikut dari folder proyek dengan emulator atau perangkat Android yang terhubung. Sesuaikan ID perangkat dengan hasil `flutter devices`.

```powershell
flutter pub get
flutter devices
flutter run -d emulator-5560
```

Di aplikasi, tambah produk dari tab **Produk**, lalu buka tab **Stok** untuk mencatat barang masuk. Jalankan `flutter analyze` dan `flutter test` untuk mengulang pemeriksaan lokal. Langkah uji pada emulator ada di [rencana pengujian](docs/pengujian.md).

`flutter build apk --debug` menghasilkan `build/app/outputs/flutter-apk/app-debug.apk`.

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

## Progres di GitHub

Lihat [issue proyek](https://github.com/fahmief/mini-erp-flutter/issues) untuk pekerjaan, bukti uji, dan status analisis Understand 2.6. Langkah per tahap ada di [roadmap](docs/roadmap.md).
