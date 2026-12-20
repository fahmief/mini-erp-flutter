# Rencana Pengujian Lite-ERP Flutter Versi 2

Versi awal punya bukti yang dapat dipakai sebagai pembanding. Skenario di bawah adalah target pengujian saat kebutuhan versi 2 diimplementasikan. [Evaluasi dan demo versi awal](../evaluasi.md)

## Pengadaan, persediaan, dan laporan

| ID | Kebutuhan | Jenis | Data uji dan hasil yang diharapkan |
| --- | --- | --- | --- |
| UJI-12 | FR-01, FR-06 | Repository dan widget | Buat pemasok `SUP-01`, gudang `GDG-01`, kategori dan produk. Coba kode dengan spasi dan kapitalisasi berbeda setelah sebelumnya tersimpan. Duplikat ditolak. Master nonaktif hilang dari pilihan transaksi baru dan tetap terbaca dari dokumen lama. |
| UJI-13 | FR-07 | Repository dan integrasi Android | Admin membuat akun Pengadaan dan Gudang. Kata sandi keliru, akun nonaktif, dan percobaan menonaktifkan atau mengubah peran Admin aktif terakhir ditolak. Aksi tulis di luar peran ditolak saat repository dipanggil langsung. Keluar mengakhiri sesi dan kembali ke login. Ulangi pada basis data hasil upgrade dari skema 3. |
| UJI-14 | FR-08 | Repository dan widget | Buat draf dengan 10 kopi × Rp8.000 dan 5 gula × Rp4.000. Nomor PO unik, total Rp100.000, dan dua detail tersimpan. Ubah draf lalu periksa total baru. Baris duplikat, kuantitas 0, atau pemasok yang nonaktif ditolak. |
| UJI-15 | FR-08, FR-11 | Repository dan widget | Setujui draf, lalu coba ubah pemasok, tanggal, atau jumlah. Isi PO tetap sama dan status tetap `APPROVED`. Ubah master sesudah persetujuan dan periksa data cetak PO yang sudah terkunci. |
| UJI-16 | FR-02, FR-09 | Repository | Coba terima `DRAFT`, PO yang sudah selesai, atau pesanan dengan jumlah fisik kurang, lebih, atau baris hilang. Semua ditolak dan jumlah masuk tiap gudang tetap. |
| UJI-17 | FR-02, FR-04, FR-09, FR-10 | Repository dan integrasi Android | Terima 10 kopi dan 5 gula untuk PO disetujui ke Gudang Utama. Satu GR dengan dua detail dan dua mutasi `IN` tersimpan. Status menjadi `COMPLETED`. Gudang Cadangan tetap 0. Dua permintaan penerimaan untuk PO yang sama menghasilkan maksimal satu GR. |
| UJI-18 | FR-02, FR-04, FR-09, FR-10 | Repository | Simulasikan kegagalan saat menulis mutasi kedua sesudah penulisan penerimaan dimulai. GR, detail, dan seluruh mutasi percobaan dibatalkan. PO tetap `APPROVED` dan saldo tetap sama. |
| UJI-19 | FR-03, FR-04, FR-05, FR-10 | Repository dan integrasi Android | Jual 3 kopi dari Gudang Utama yang memiliki 10. Tercatat mutasi `OUT` 3 dan saldo 7. Coba jual 8 dari Gudang Utama lalu 1 dari Gudang Cadangan yang kosong. Kedua percobaan ditolak, jumlah transaksi tetap satu, dan riwayat menunjukkan gudang transaksi yang berhasil. |
| UJI-20 | FR-04, FR-10, FR-11 | Widget dan integrasi Android | Dengan stok minimum kopi 8, saldo 7 ditandai. Kartu mutasi gudang menampilkan satu IN dan satu OUT dengan dokumen asal. PDF PO memuat nomor, pemasok, dua baris, harga beli, dan total Rp100.000. Filter tanggal dan gudang menampilkan GR yang sesuai. |
| UJI-21 | FR-01 sampai FR-11 | Manual Android | Jalankan skenario demo dengan tiga akun dan dua gudang. Tutup APK dan buka ulang. PO dan GR tetap dapat ditelusuri, sisa kopi 7 di Gudang Utama, dan satu penjualan tersedia di riwayat. [Skenario demo](prd.md#skenario-demo) |

## Migrasi dan regresi

| ID | Kebutuhan | Jenis | Data uji dan hasil yang diharapkan |
| --- | --- | --- | --- |
| UJI-22 | FR-01, FR-02, FR-04, FR-10 | Repository | Upgrade basis data versi 1 yang memuat satu produk dengan 10 unit penerimaan. Produk dan penerimaan tetap tersedia, saldo Gudang Utama 10, dan satu mutasi `IN` punya referensi ke dokumen lama. |
| UJI-23 | FR-01 sampai FR-05, FR-10 | Repository dan integrasi Android | Upgrade versi 2 yang memuat 10 unit masuk dan satu penjualan 3 unit seharga Rp12.000 per unit. Gudang Utama bersisa 7. Buka ulang database dan verifikasi jumlah mutasi, ID, tanggal, serta harga dari transaksi lama. |
| UJI-24 | FR-01 sampai FR-11 | Repository | Bandingkan instalasi baru dengan hasil upgrade versi yang didukung. Pastikan tabel, indeks unik, foreign key, dan fitur dasar bisa dipakai pada kedua jalur. |
| UJI-25 | FR-03, FR-04, FR-05, FR-10 | Repository | Simulasikan kegagalan tulis mutasi keluar pada penjualan dua produk. Kepala penjualan, detail, dan mutasinya batal. Saldo dan jumlah transaksi sama dengan sebelum percobaan. |

Ulangi UJI-01 sampai UJI-11 untuk perilaku awal. Skenario penerimaan dari versi awal dijalankan dengan GR dari PO yang disetujui. Skenario penjualan dan ringkasan memakai gudang yang sama dengan sumber stoknya. [Skenario versi awal](../pengujian.md#skenario-uji-flutter)

## Function Point dan analisis kode

Baseline versi awal adalah **36,34 FP** dari 46 CFP dan 14 RCAF. Susun ulang penilaian berdasarkan fungsi yang benar-benar masuk versi 2 dan batas sistem Android dengan SQLite lokal. Gunakan bobot dan faktor dari materi pertemuan 14. [Perhitungan versi awal](../pengujian.md#function-point-mvp)

| Komponen | Yang ditinjau untuk versi 2 |
| --- | --- |
| Input | Master pengadaan, akun dan login, buat atau ubah draf PO, persetujuan, penerimaan, dan penjualan dengan pilihan gudang. Tinjau input barang masuk dari versi awal setelah GR menjadi alur inputnya. |
| Output | PDF PO dan ringkasan stok dengan kalkulasi per gudang. |
| Query online | Pencarian master, daftar dan rincian PO, kartu mutasi, serta riwayat penerimaan dan penjualan. |
| File logis | Kelompok data dikenali pengguna, termasuk akun, master, PO, penerimaan, penjualan, dan kartu mutasi. Kepala dan detail dari satu dokumen dipertimbangkan sebagai satu kelompok logis. |
| Interface eksternal | Tinjau integrasi data terhadap batas sistem saat implementasi ditutup. Scope saat ini menggunakan satu SQLite lokal. |

Setelah fitur stabil, catat fungsi, tingkat kompleksitas, bobot CFP dan alasan RCAF. Hitung `FP = CFP × (0,65 + 0,01 × RCAF)`. Simpan nilai bersama commit yang menjadi dasar pengukuran.

Understand Build 1270 terpasang dalam mode Demo. CLI menolak Dart saat memilih bahasa proyek. Hasil `flutter analyze`, jumlah baris sumber, dan cakupan tes tersedia untuk didiskusikan dengan dosen sebagai pengganti. [Laporan pertemuan 14](demo-pertemuan-14.md#3-understand-26-dan-analisis-kode) · [Status Understand 2.6](https://github.com/fahmief/mini-erp-flutter/issues/2)

## Bukti tiap tahap

1. Jalankan `flutter analyze` dan `flutter test` setelah perubahan aplikasi. Ulangi skenario Android yang terdampak di emulator uji.
2. Catat ID skenario, lingkungan, data awal, hasil aktual, status, dan commit. Lampirkan log atau bukti layar dengan data fiktif.
3. Buat APK final dari commit yang sama dengan evaluasi. Uji alur demo, penolakan input, dan persistensi setelah aplikasi dibuka kembali.

## Hasil V2-02 Master Data

Pada 7 Desember 2026, kode Master Data diuji dengan Flutter 3.50.2 dan Dart 3.14.2. `flutter analyze --no-pub` selesai tanpa temuan. Sebanyak 20 tes lokal dan dua tes integrasi pada Android 7.0 API 24 x86_64 lulus. [Commit aplikasi](https://github.com/fahmief/mini-erp-flutter/commit/ef2360c6eddfaf5cfe3f00c6d91b0f2418ce12d1)

| Skenario | Hasil tahap ini |
| --- | --- |
| UJI-12 | Kategori, pemasok, dan gudang dapat ditambah. Pemasok dapat ditemukan lewat kode. Kode pemasok dan gudang serta nama kategori yang duplikat ditolak setelah normalisasi. Produk dapat memakai kategori, satuan, dan stok minimum. Form barang masuk dan penjualan memilih produk aktif, dan transaksi sebelumnya tetap tampil setelah produk dinonaktifkan. |
| Migrasi Master Data pada UJI-22 | Upgrade SQLite dari skema 1 ke 3 mempertahankan ID, SKU, dan penerimaan. Produk lama memperoleh kategori Umum, satuan Pcs, dan stok minimum 0. Penjualan tetap dapat dicatat setelah upgrade. |
| Migrasi Master Data pada UJI-23 | Upgrade dari skema 2 ke 3 di Android mempertahankan stok 7, ID penjualan, waktu transaksi, dan harga satuan Rp12.000. Kategori, pemasok, gudang, dan perubahan produk terbaca setelah database dibuka ulang. |
| Regresi aplikasi versi awal | Tes Android pada database baru tetap dapat mencatat penerimaan 10 unit dan penjualan 3. Penjualan 8 unit ditolak saat stok 7, dan harga transaksi lama tetap Rp12.000 setelah harga master berubah. |

APK debug reguler berhasil dipasang dan dibuka. Pemasok fiktif dengan masukan kode `sup-uji-v2` tampil sebagai `SUP-UJI-V2` dan masih tersedia setelah aplikasi dihentikan dan dibuka kembali. [Log verifikasi](bukti/master-data.txt) · [Layar setelah buka ulang](bukti/master-data-android.png)

Pemeriksaan ledger dan saldo per gudang pada UJI-22 dan UJI-23 dilanjutkan saat penerimaan PO diterapkan pada V2-05.

## Hasil V2-03 Login dan Hak Akses

Pada 14 Desember 2026, `flutter analyze --no-pub` selesai tanpa temuan. Sebanyak 24 tes lokal di Windows dan tiga tes integrasi di emulator Android 7.0 API 24 x86_64 lulus. Pengujian memakai Flutter 3.50.2 dan Dart 3.14.2. [Commit aplikasi](https://github.com/fahmief/mini-erp-flutter/commit/8edd4330d1813bcb03bf4687b48316269800b4ef)

| Skenario | Hasil |
| --- | --- |
| UJI-13. Setup dan login | Dua permintaan setup hanya membuat satu Admin. Nama pengguna duplikat ditolak setelah normalisasi. Kata sandi sama pada dua akun menghasilkan salt berbeda. Kata sandi keliru gagal masuk. |
| UJI-13. Peran dan sesi | Admin membuat akun Pengadaan dan Gudang. Pengadaan membaca produk serta pemasok tanpa aksi ubah. Gudang mencatat barang masuk. Repository menolak akses ke aksi yang berada di luar peran atau setelah pengguna keluar. |
| UJI-13. Kelola akun | Perubahan peran dan reset kata sandi berlaku pada login berikutnya. Aplikasi menolak login akun nonaktif, penonaktifan Admin aktif terakhir, dan perubahan peran Admin aktif terakhir. Reset kata sandi akun Admin yang sedang dipakai menutup sesi dan mengembalikan pengguna ke layar masuk. |
| UJI-13. Migrasi | Pada Android, upgrade skema 3 ke 4 mempertahankan data pemasok, stok 7 unit, serta transaksi lama senilai Rp12.000 per unit. Penambahan 2 unit oleh Gudang membuat stok menjadi 9. |
| Regresi | Uji Master Data dengan migrasi dari skema 2 serta uji penerimaan, penjualan, dan riwayat pada database baru lulus dengan akun Admin yang sudah masuk. |

APK debug reguler berhasil dipasang. Setelah Admin demo dibuat, proses aplikasi dihentikan dan dibuka kembali. Layar masuk tampil, Admin yang tersimpan bisa masuk, dan akunnya tersedia di daftar pengguna. [Log pengujian](bukti/login-dan-hak-akses.txt) · [Layar masuk](bukti/login-android.png) · [Daftar akun](bukti/akun-android.png)

## Hasil V2-04 Purchase Order

Pada 14 Desember 2026, `flutter analyze --no-pub` selesai tanpa temuan dan 28 tes lokal lulus. [Commit aplikasi](https://github.com/fahmief/mini-erp-flutter/commit/fdd7e4f52e1edac6958e8b02c829bc18e7868aa3)

| Skenario | Hasil |
| --- | --- |
| UJI-14. Draf | PO dua barang bernilai Rp100.000. Mengubah jumlah kopi dari 10 ke 11 menghasilkan Rp108.000 pada nomor PO yang sama. Repository menolak pemasok atau barang nonaktif, barang duplikat, kuantitas nol, dan harga beli negatif. Kegagalan tulis detail membatalkan seluruh perubahan draf. |
| UJI-15. Persetujuan | PO yang disetujui terkunci dan menyimpan identitas pemasok serta barang meskipun master diubah. Repository menolak persetujuan dengan revisi lama serta penyimpanan dari peran yang tidak berwenang. Gudang dapat membuka PO yang sudah disetujui. |
| Migrasi dan persistensi Android | Upgrade skema 4 ke 5 mempertahankan akun serta master. PO `PO-000001` dengan dua detail, total Rp108.000, dan status `APPROVED` tetap terbaca setelah database dibuka ulang. Stok tetap 0 selama pemesanan dan persetujuan. |

Uji perubahan snapshot pada UJI-15 mencakup data dokumen. Pencetakan PDF dijadwalkan pada V2-06.

Tiga skenario integrasi lulus pada emulator Android API 24 x86_64. Skenario mencakup alur PO, regresi login, dan regresi penjualan serta riwayat. Alur PO juga lulus saat diulang pada kode akhir. APK debug berhasil dipasang dan dibuka pada emulator uji. [Log pengujian](bukti/purchase-order.txt)

Perhitungan Function Point untuk versi V2-04, hasil cakupan uji lokal, dan status Understand 2.6 tersedia di [laporan demo pertemuan 14](demo-pertemuan-14.md).

## Hasil V2-05 Penerimaan PO dan Stok per Gudang

Pada 20 Desember 2026, analyzer selesai tanpa temuan, 32 tes lokal lulus, dan empat skenario integrasi lulus pada emulator Android API 24 x86_64. [Commit aplikasi](https://github.com/fahmief/mini-erp-flutter/commit/cb1fd8b) · [Bukti pengujian](bukti/goods-receipt.txt)

| Skenario | Hasil |
| --- | --- |
| UJI-16 hingga UJI-18 | Penerimaan draf, jumlah fisik yang berbeda, dan gudang nonaktif ditolak. Dua permintaan untuk satu PO menghasilkan satu GR dengan dua mutasi. Kegagalan pada mutasi kedua membatalkan GR dan membiarkan PO tetap disetujui. |
| UJI-19 dan UJI-25 | Checkout membaca saldo gudang terpilih. Penjualan 3 unit menyisakan 7 dari 10, sedangkan pengambilan dari gudang kosong ditolak. Kegagalan penulisan mutasi kedua membatalkan seluruh penjualan. |
| UJI-22 hingga UJI-24 | Pengujian lokal dan Android memeriksa upgrade dari skema 1 sampai 5 ke skema 6. Data historis, saldo, harga transaksi dan asal mutasi dapat dibaca. Status PO disetujui tetap tersedia setelah upgrade dari skema 5. |
| Regresi Android | Login dan akses per peran, Master Data, draf dan persetujuan PO, kartu mutasi, serta riwayat penjualan lulus. Petugas Gudang menerima PO dan saldo versi lama bertambah dari 7 ke 9 pada Gudang Utama. |

## Hasil V2-06 Versi Akhir

Pada 20 Desember 2026, analyzer selesai tanpa temuan dan 35 tes lokal lulus dengan cakupan baris 51,92%. Lima skenario Android lulus pada emulator API 24 x86_64. Pengujian mencakup UJI-20 dan UJI-21 serta empat regresi untuk login, penjualan, master data dan migrasi, serta persetujuan PO. [Commit aplikasi](https://github.com/fahmief/mini-erp-flutter/commit/2da36dffd20be1e48dc97ec03713d67978fa6a65) · [Evaluasi dan rincian uji](evaluasi.md)
