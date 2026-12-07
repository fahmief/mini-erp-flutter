# Rencana Pengujian dan Pengukuran Mini ERP

Pertemuan 14 meminta Function Point dan analisis dengan Understand 2.6 pada slide 23. Function Point memperkirakan ukuran fungsional dari kebutuhan. Understand digunakan untuk menganalisis kode. Uji Flutter memeriksa perilaku aplikasi dan menghasilkan bukti demo.

## Function Point MVP

Penghitungan memakai fitur FR-01 sampai FR-05 yang tersedia pada commit MVP [`d5fa169`](https://github.com/fahmief/mini-erp-flutter/commit/d5fa169019fd651717bf90778322f85ccde746e0). Batas aplikasi mencakup satu operator Android dan database SQLite lokal. Bobot mengikuti blanko pertemuan 14 slide 11. Istilah *query online* pada blanko mencakup pencarian atau penayangan interaktif di perangkat.

| Kebutuhan | Fungsi yang dihitung | Komponen | Kompleksitas | CFP |
| --- | --- | --- | --- | ---: |
| FR-01 | Tambah produk | Input | Sederhana. Menyimpan SKU, nama, dan harga pada master produk. | 3 |
| FR-01 | Ubah produk | Input | Sederhana. Memperbarui nama dan harga pada satu produk. | 3 |
| FR-02 | Catat barang masuk | Input | Sederhana. Memilih satu produk dan mencatat satu kuantitas. | 3 |
| FR-03 | Simpan penjualan | Input | Menengah. Memvalidasi stok beberapa produk, menghitung total, dan menyimpan kepala serta detail secara atomik. | 4 |
| FR-04 | Tampilkan ringkasan stok | Output | Menengah. Menjumlahkan barang masuk dan terjual lalu menghitung saldo per produk. | 5 |
| FR-01 | Cari produk berdasarkan SKU atau nama | Query online | Sederhana. Menyaring satu daftar dengan satu kata kunci. | 3 |
| FR-05 | Tampilkan riwayat dan detail menurut tanggal | Query online | Menengah. Mengambil kepala transaksi, detail, dan informasi produk. | 4 |
| FR-01 | Data produk | File logis | Sederhana. Satu kelompok data master produk. | 7 |
| FR-02 | Data barang masuk | File logis | Sederhana. Satu kelompok catatan penerimaan. | 7 |
| FR-03, FR-05 | Data penjualan | File logis | Sederhana. Kepala dan detail penjualan membentuk satu kelompok data transaksi. | 7 |

Total di keranjang dan pesan hasil simpan dihitung bersama fungsi penjualan. Penayangan dan rincian riwayat dihitung sebagai satu query karena rincian dibuka dari hasil filter tanggal yang sama. Aplikasi mengelola seluruh data dalam batasnya sehingga jumlah interface eksternal adalah 0.

| Komponen | Sederhana (jumlah × bobot) | Menengah (jumlah × bobot) | Kompleks (jumlah × bobot) | CFP |
| --- | ---: | ---: | ---: | ---: |
| Input | 3 × 3 | 1 × 4 | 0 × 6 | 13 |
| Output | 0 × 4 | 1 × 5 | 0 × 7 | 5 |
| Query online | 1 × 3 | 1 × 4 | 0 × 6 | 7 |
| File logis | 3 × 7 | 0 × 10 | 0 × 15 | 21 |
| Interface eksternal | 0 × 5 | 0 × 7 | 0 × 10 | 0 |
| **Total CFP** | | | | **46** |

### Penilaian RCAF

Skor 0–5 mengikuti faktor pada slide 12. Nilainya merupakan penilaian terhadap kebutuhan dan implementasi MVP.

| No. | Faktor | Nilai | Alasan |
| ---: | --- | ---: | --- |
| 1 | Backup dan recovery | 0 | Fitur backup dan pemulihan data berada di luar scope. |
| 2 | Komunikasi data | 0 | Operasi berjalan secara lokal. |
| 3 | Pemrosesan terdistribusi | 0 | Semua proses berjalan di satu perangkat. |
| 4 | Kebutuhan kinerja | 1 | Daftar dan kalkulasi stok dibuat untuk volume transaksi toko kecil. |
| 5 | Lingkungan operasional | 1 | Satu platform Android dan penyimpanan lokal. |
| 6 | Pengetahuan pengembang | 2 | Implementasi membutuhkan Dart, state Flutter, dan transaksi SQLite. |
| 7 | Pemutakhiran file master | 1 | Operator memperbarui nama dan harga satu produk per aksi. |
| 8 | Instalasi | 1 | Demo memakai satu aplikasi Android dengan database yang dibuat saat pertama berjalan. |
| 9 | Kompleksitas input, output, query, dan file | 2 | Ada form penjualan multi-item, riwayat, dan ringkasan stok dari data terkait. |
| 10 | Pemrosesan data | 2 | Checkout memvalidasi stok dan menyimpan beberapa baris secara atomik. |
| 11 | Keterbatasan penggunaan kembali kode | 1 | Kontrak repository dapat dipakai oleh beberapa layar. Aturan checkout mengikuti kasus toko ini. |
| 12 | Variasi organisasi pelanggan | 0 | Alur operasi dibuat untuk satu toko. |
| 13 | Perubahan dan fleksibilitas | 1 | Nama dan harga produk bisa berubah melalui aplikasi. |
| 14 | Kemudahan penggunaan | 2 | Form punya validasi, umpan balik penyimpanan, dan pesan yang menyebut produk saat stok kurang. |
| | **Total RCAF** | **14** | |

**Ukuran fungsional MVP adalah 36,34 FP.** Sesuai rumus di slide 10, `FP = CFP × (0,65 + 0,01 × RCAF) = 46 × (0,65 + 0,01 × 14) = 46 × 0,79 = 36,34 FP`. Nilai ini mengukur ukuran fungsi dalam scope MVP. Hasil uji perilaku dan metrik kode dicatat pada [laporan evaluasi](evaluasi.md).

## Pemeriksaan Understand 2.6

Per 7 Desember 2026, percobaan masih menunggu akses ke installer dan lisensi Understand 2.6. SciTools mencatat rilis 2.6 pada September 2010. Daftar bahasa di dokumentasi SciTools yang diperiksa tidak mencantumkan Dart. Dukungan pada versi yang diminta perlu dibuktikan dengan menjalankan versi itu. [Catatan rilis Understand 2.6](https://documentation.scitools.com/help/release-notes/releases/understand-2-6.html) · [Daftar bahasa SciTools](https://documentation.scitools.com/help/getting-started/supported-languages.html)

Jika build tersedia, gunakan [InventoryViewModel](../lib/src/inventory_view_model.dart) sebagai contoh berkas Dart dengan kelas, metode, dan percabangan. Catat temuannya di [issue evaluasi Understand](https://github.com/fahmief/mini-erp-flutter/issues/2).

1. Coba buat proyek analisis untuk satu berkas `.dart` yang berisi kelas, metode, dan satu percabangan. Gunakan berkas latihan atau contoh kecil.
2. Periksa apakah Understand mengenali Dart, mengindeks kelas dan metode, serta memberikan metrik untuk kode Dart itu sendiri. Catat build, berkas yang dicoba, hasil, dan tangkapan layar.
3. Jika Dart gagal dikenali atau metrik Dart tidak tersedia, bawa bukti tersebut ke dosen untuk menyepakati alat dan metrik pengganti. Catat keputusan di issue evaluasi. `flutter analyze` tetap dipakai sebagai pemeriksaan statis tambahan.
4. Setelah MVP selesai, jalankan alat yang disepakati pada kode aplikasi di `lib/` dan catat commit, versi alat, serta berkas yang dianalisis. Lampirkan output aktual, misalnya LOC atau kompleksitas siklomatik jika tersedia, dan jelaskan temuan pada bagian kode yang relevan.

## Skenario uji Flutter

Jalankan unit test, widget test, dan tes repository SQLite pada komputer pengembang dengan `flutter test`. Uji integrasi yang memakai plugin SQLite Android dijalankan dengan `integration_test`. Gunakan database uji berisi data fiktif. [Jenis pengujian Flutter](https://docs.flutter.dev/testing/overview) · [Integration test](https://docs.flutter.dev/testing/integration-tests)

| ID | Fitur | Jenis | Skenario dan hasil yang diharapkan |
| --- | --- | --- | --- |
| UJI-01 | FR-01 | Integrasi | Simpan `KOPI-01`, lalu coba tambah produk dengan ` kopi-01 `. Aplikasi menolak duplikat dan satu produk tersimpan. |
| UJI-02 | FR-01 | Widget | Cari fragmen nama atau SKU yang tersedia dan pastikan hasilnya cocok. Kata kunci yang tidak cocok menampilkan pesan hasil kosong. |
| UJI-03 | FR-02 | Widget | Coba simpan jumlah masuk `0`, `-1`, dan teks. Form menampilkan pesan validasi dan penyimpanan tidak dipanggil. |
| UJI-04 | FR-02, FR-04 | Integrasi | Buat produk baru dan catat 10 unit masuk. Ringkasan menyajikan jumlah masuk 10, terjual 0, dan sisa 10. |
| UJI-05 | FR-03, FR-04, FR-05 | Integrasi | Dengan stok yang cukup, jual 3 unit seharga Rp12.000 dan 2 unit produk lain seharga Rp5.000. Total Rp46.000. Satu transaksi dengan dua detail tersimpan dan stok kedua produk berkurang sesuai jumlah jual. |
| UJI-06 | FR-03 | Integrasi repository | Jalankan validasi stok dengan saldo 7. Jumlah jual 7 diterima. Jika SKU yang sama dimasukkan dua kali dengan jumlah 3 dan 5, gabungkan menjadi 8 dan tolak. |
| UJI-07 | FR-03, FR-04, FR-05 | Integrasi | Simpan keranjang dengan dua produk dan jumlah produk kedua melebihi stok. Aplikasi menyebut stok yang kurang. Stok kedua produk dan jumlah transaksi tetap sama. |
| UJI-08 | FR-03, FR-04, FR-05 | Integrasi | Simulasikan kegagalan tulis detail setelah penyimpanan kepala penjualan dimulai. Transaksi dibatalkan seluruhnya dan stok serta riwayat tetap sama. |
| UJI-09 | FR-01, FR-05 | Integrasi | Jual produk dengan harga Rp12.000 lalu ubah harga master menjadi Rp15.000. Riwayat transaksi lama menampilkan Rp12.000. Transaksi baru memakai Rp15.000. |
| UJI-10 | FR-02, FR-03, FR-04, FR-05 | Manual Android | Jalankan [alur demo](../README.md#alur-demo-mvp), hentikan, lalu buka ulang aplikasi tanpa menghapus data. Ringkasan masih menunjukkan 7 unit dan riwayat memuat satu transaksi. |
| UJI-11 | FR-05 | Integrasi | Siapkan dua transaksi pada dua hari yang berurutan menurut zona waktu perangkat. Saat operator memilih salah satu tanggal, riwayat menampilkan transaksi pada tanggal tersebut. |

Untuk setiap eksekusi, catat ID skenario, tanggal, commit, perangkat atau emulator, data awal, hasil aktual, status lulus atau gagal, serta tautan log atau tangkapan layar. Untuk perbaikan, hubungkan issue atau PR dengan skenario yang gagal dan simpan hasil uji ulang.

### Hasil tahap persediaan

Pada 7 Desember 2026, `flutter analyze` selesai tanpa temuan dan keenam tes lokal lulus di Windows dengan Flutter 3.50.2. UJI-01 sampai UJI-04 mencakup penolakan SKU duplikat, pencarian dan hasil kosong, validasi input penerimaan, dan kenaikan stok. Tes tambahan lulus untuk perubahan nama dan harga serta penolakan jumlah masuk nol di repository.

Skenario Android lulus pada emulator API 24 x86_64. Dari tampilan aplikasi, `kopi-01` tersimpan sebagai `KOPI-01` dengan harga Rp12.000. Penerimaan 10 unit mengubah tampilan stok dari 0 ke 10. Setelah database SQLite dibuka ulang, SKU dan stok 10 unit tetap terbaca.

APK debug reguler juga berhasil dipasang dan dibuka ke layar Produk pada emulator yang sama.

### Hasil tahap penjualan

Pada 7 Desember 2026, `flutter analyze` selesai tanpa temuan dan 14 tes lokal lulus dengan Flutter 3.50.2. UJI-05 sampai UJI-08 memverifikasi total Rp46.000 untuk dua produk, penerimaan saat jumlah jual sama dengan stok, penolakan stok kurang, dan rollback ketika penyimpanan detail kedua gagal. Tes tambahan memverifikasi bahwa dua checkout bersamaan tidak dapat menjual stok yang sama dan bahwa migrasi SQLite versi 1 membawa produk serta penerimaan ke versi 2.

Pada emulator uji Android API 24 x86_64, pencatatan penjualan 3 unit dari stok 10 unit menampilkan total Rp36.000. Aplikasi menolak penjualan 8 unit saat tersisa 7 unit. Setelah database dibuka ulang, stok masih 7 unit dan satu penjualan dengan harga satuan Rp12.000 terbaca.

Pada tahap penjualan, UJI-09 memeriksa harga transaksi sebelum dan sesudah perubahan harga master di SQLite.

### Hasil tahap riwayat

Pada 7 Desember 2026, `flutter analyze` selesai tanpa temuan dan 17 tes lokal lulus dengan Flutter 3.50.2. UJI-11 memeriksa batas tengah malam berdasarkan hari lokal dan urutan transaksi terbaru. Tes ViewModel memastikan respons untuk tanggal lama tidak menggantikan hasil tanggal yang dipilih kemudian.

Tes integrasi Android API 24 x86_64 lulus. Setelah harga master diubah menjadi Rp15.000, layar Riwayat tetap menampilkan Rp12.000 per unit untuk penjualan lama (UJI-09). Memilih tanggal sebelumnya menampilkan keadaan kosong (UJI-11).

Untuk UJI-10, alur diperiksa dengan membuka ulang database pada tes integrasi dan dengan menghentikan lalu membuka kembali proses APK reguler di emulator uji. Stok masih 7 unit dan layar Riwayat memuat satu transaksi dengan harga Rp12.000 per unit.

Lihat [hasil evaluasi akhir MVP](evaluasi.md) untuk hasil uji ulang atas versi yang sama dengan APK demo, bukti, dan perintah pengujian.

## Materi kuliah

- *13_Flutter#2.pptx*, slide 4, 18, dan 34–36 untuk ViewModel, repository, dan pengujian.
- *14_PengujianPL.pptx*, slide 10–12 dan 15–18 untuk metode Function Point, serta slide 23 untuk tugas evaluasi.
