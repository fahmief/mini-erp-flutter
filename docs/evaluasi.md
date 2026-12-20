# Evaluasi Pertemuan 14 dan Demo Mini ERP

**Versi uji dan APK** [`d5fa169`](https://github.com/fahmief/mini-erp-flutter/commit/d5fa169019fd651717bf90778322f85ccde746e0) · **Tanggal** 7 Desember 2026 · **Perangkat** Android 7.0 API 24 x86_64

Salinan bersih commit MVP memakai Flutter 3.50.2, Dart 3.14.2, dan dependensi dari `pubspec.lock`. Alur uji mencakup produk, barang masuk, penjualan, ringkasan stok, dan riwayat. Data uji dan demo bersifat fiktif.

## Function Point

**36,34 FP** dari 46 CFP dan 14 RCAF. Ringkasan stok dihitung sebagai output karena menurunkan saldo dari penerimaan dan penjualan. Penyimpanan penjualan mencakup validasi beberapa produk serta satu transaksi database. [Rincian perhitungan](pengujian.md#function-point-mvp)

## Hasil pengujian

| Pemeriksaan | Lingkungan | Hasil |
| --- | --- | --- |
| `flutter analyze` | Windows | Selesai tanpa temuan. |
| `flutter test --coverage` | Windows, database SQLite uji dan widget Flutter | 17 tes lulus. Cakupan baris 81,87% (551 dari 673 baris yang tercatat dalam LCOV). |
| `integration_test/inventory_android_test.dart` | `Mini_ERP_Test_API_24` dengan plugin SQLite Android | 1 tes lulus. Penjualan, penolakan stok kurang, perubahan harga master, filter tanggal, dan pembukaan ulang database diperiksa melalui alur uji. |
| Alur demo pada APK debug | `Mini_ERP_Test_API_24` dengan database baru | Produk dan stok tersimpan. Stok tersisa 7 unit dan riwayat memuat satu penjualan setelah aplikasi dihentikan dan dibuka kembali. |

[Log Flutter di Windows](bukti/pengujian-windows.txt) · [Data cakupan LCOV](bukti/cakupan-flutter.info) · [Log integrasi Android dan build APK](bukti/pengujian-android.txt)

| Skenario | Hasil aktual | Status |
| --- | --- | --- |
| UJI-01 | SKU `KOPI-01` dan ` kopi-01 ` terdeteksi sebagai duplikat. Satu produk tersimpan. | Lulus |
| UJI-02 | Pencarian menurut SKU dan nama menemukan produk. Kata kunci yang tidak cocok menampilkan hasil kosong. | Lulus |
| UJI-03 | Form barang masuk menolak `0`, `-1`, dan teks sebelum memanggil penyimpanan. | Lulus |
| UJI-04 | Penerimaan 10 unit mengubah sisa dari 0 ke 10. Pada stok awal 0, jumlah terjual tetap 0 setelah penerimaan. | Lulus |
| UJI-05 | Penjualan 3 kopi dan 2 gula menghasilkan Rp46.000 serta dua detail. Sisa stok kopi 7 dan gula 6. | Lulus |
| UJI-06 | Dengan stok 7, gabungan 3 + 5 ditolak. Gabungan 3 + 4 tersimpan dan sisa menjadi 0. | Lulus |
| UJI-07 | Kekurangan stok gula membatalkan seluruh penjualan dua produk. Stok dan jumlah transaksi tetap sama. | Lulus |
| UJI-08 | Kegagalan tulis yang disimulasikan pada detail kedua membatalkan kepala dan seluruh detail. Stok sebelum percobaan tetap terbaca. | Lulus |
| UJI-09 | Riwayat lama menyimpan Rp12.000 per unit setelah harga master berubah. Transaksi baru memakai Rp15.000 pada tes repository. | Lulus |
| UJI-10 | Proses APK dihentikan dan dibuka kembali. Stok tetap 7 unit dan riwayat memuat Penjualan #1 untuk 3 unit kopi. | Lulus |
| UJI-11 | Riwayat mengelompokkan transaksi di batas tengah malam menurut waktu lokal dan mengurutkan transaksi terbaru dulu. Pilihan tanggal sebelumnya menampilkan hasil kosong pada uji Android. | Lulus |

Skenario UJI-01 sampai UJI-09 dan UJI-11 diperiksa oleh tes repository, widget, atau integrasi Android. UJI-10 menjalankan APK reguler lewat antarmuka di emulator.

## Analisis kode Dart

| Metrik | Hasil | Cara ukur |
| --- | --- | --- |
| Ukuran kode sumber | 10 berkas Dart dan 1.607 baris fisik di `lib/` | Hitung seluruh baris berkas `*.dart`, termasuk baris kosong dan komentar. |
| Cakupan repository SQLite | 98,37% (121 dari 123 baris tercatat) | Rekaman LCOV untuk `erp_database.dart` dari tes lokal. |
| Kompleksitas siklomatik checkout | 4 pada badan `saveSale` dan 6 pada callback transaksi | Hitung manual dengan 1 sebagai jalur dasar, lalu tambah 1 per `if` dan `for`. Badan metode memiliki 2 `if` dan 1 `for`. Callback memiliki 2 `if` dan 3 `for`, termasuk satu `for` pembentuk koleksi. [Kode pada commit yang diuji](https://github.com/fahmief/mini-erp-flutter/blob/d5fa169019fd651717bf90778322f85ccde746e0/lib/src/erp_database.dart#L184) |

Cabang validasi stok dan rollback berada pada checkout. UJI-06 sampai UJI-08 memeriksa batas stok dan memastikan penolakan atau kegagalan tulis tidak meninggalkan transaksi parsial. Cakupan baris mencatat baris yang dijalankan. Hasil perilaku dinilai dari pemeriksaan kondisi pada setiap tes.

### Understand 2.6

Percobaan Understand 2.6 masih terbuka. Dosen memberikan ketentuan tugas tanpa installer. Akses ke build 2.6 dan lisensinya belum tersedia, dan daftar bahasa resmi SciTools yang diperiksa tidak mencantumkan Dart. Hasil analisis Dart di atas berasal dari Flutter, LCOV, dan peninjauan kode. Penggunaan hasil tersebut sebagai pengganti untuk rubrik menunggu konfirmasi dosen. [Daftar bahasa resmi SciTools](https://documentation.scitools.com/help/getting-started/supported-languages.html) · [Issue ERP-02](https://github.com/fahmief/mini-erp-flutter/issues/2)

## Demo Android

Ikuti [alur demo di README](../README.md#alur-demo-mvp) memakai Kopi Bubuk, `KOPI-01`, Rp12.000 per unit, dan stok awal 0. Setelah menerima 10 unit, simpan 3 unit senilai Rp36.000. Coba menjual 8 unit, lalu tutup dan buka aplikasi untuk memeriksa sisa stok dan riwayat.

[Bukti penolakan penjualan](bukti/stok-kurang.png) · [Bukti sisa stok setelah buka ulang](bukti/stok-setelah-buka-ulang.png) · [Bukti riwayat setelah buka ulang](bukti/riwayat-setelah-buka-ulang.png)

**SHA-256 APK yang diuji** `f3dcb1a2fb65a40b58785faed3b58414a2e31e2c7ca1db906f9765212780d8e7`

### Mengulang pengujian dan build

Jalankan perintah dari salinan commit MVP. Pilih ID perangkat Android dari hasil `flutter devices` untuk uji integrasi.

```powershell
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --reporter expanded --coverage
flutter devices
$perangkatUji = Read-Host 'ID emulator uji'
flutter test --no-pub --reporter expanded -d $perangkatUji integration_test/inventory_android_test.dart
flutter build apk --debug --no-pub
```

Hasil build tersedia di `build/app/outputs/flutter-apk/app-debug.apk`. Pasang APK pada emulator uji, jalankan alur di README, dan simpan bukti jika hasilnya berubah. [Rencana pengujian](pengujian.md) · [Issue ERP-08](https://github.com/fahmief/mini-erp-flutter/issues/8)
