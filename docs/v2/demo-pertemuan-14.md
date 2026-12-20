# Demo dan Evaluasi Pertemuan 14

**Lite-ERP Flutter** · Framework Aplikasi Berorientasi Objek · 14 Desember 2026

Versi demo memakai Flutter, Dart, dan SQLite di Android. Evaluasi memakai commit aplikasi `fdd7e4f` dengan skema SQLite 5. APK dari commit itu berhasil dipasang dan dibuka pada emulator uji Android 7.0 API 24 x86_64. [Commit aplikasi](https://github.com/fahmief/mini-erp-flutter/commit/fdd7e4f52e1edac6958e8b02c829bc18e7868aa3) · [PR Purchase Order](https://github.com/fahmief/mini-erp-flutter/pull/16) · [Log Android dan build APK](bukti/purchase-order.txt)

| Tersedia pada versi demo | Tahap berikutnya |
| --- | --- |
| Akun lokal Admin, Pengadaan, dan Gudang. Master produk, kategori, pemasok, dan gudang. PO multi-item dari draf sampai persetujuan. Alur barang masuk langsung, stok, penjualan, dan riwayat versi awal. | Penerimaan berdasarkan PO, mutasi dan saldo per gudang, serta laporan dan PDF. |

## 1. Function Point versi demo

Estimasi mengikuti bobot CFP dan skala RCAF dari materi pertemuan 14 slide 10–12. Batas sistemnya adalah aplikasi Android pada satu perangkat dengan basis data lokal yang dikelola aplikasi. Kompleksitas dinilai dari banyaknya kelompok data yang terlibat, aturan yang divalidasi, dan hasil yang dilihat operator.

| Kelompok | Sederhana | Menengah | Kompleks | CFP |
| --- | ---: | ---: | ---: | ---: |
| Input | 13 × 3 | 5 × 4 | 0 × 6 | 59 |
| Output | 0 × 4 | 1 × 5 | 0 × 7 | 5 |
| Query online | 5 × 3 | 2 × 4 | 0 × 6 | 23 |
| File logis | 7 × 7 | 1 × 10 | 0 × 15 | 59 |
| Interface eksternal | 0 × 5 | 0 × 7 | 0 × 10 | 0 |
| **Total** | | | | **146** |

### Fungsi yang dihitung

| Komponen | Fungsi |
| --- | --- |
| 13 input sederhana | Tambah dan ubah produk (2). Catat barang masuk langsung (1). Tambah dan ubah kategori, pemasok, serta gudang (6). Siapkan Admin pertama, buat akun, masuk, dan keluar (4). |
| 5 input menengah | Simpan penjualan multi-item, ubah akun, buat draf PO, ubah draf PO, dan setujui PO. |
| 1 output menengah | Ringkasan stok yang menjumlahkan barang masuk dan penjualan lalu menghitung saldo. |
| 5 query sederhana | Cari produk, kategori, pemasok, dan gudang serta lihat daftar akun. |
| 2 query menengah | Lihat riwayat penjualan per tanggal beserta detail dan lihat daftar PO dengan filter, total, dan rincian. |
| 7 file logis sederhana | Produk, barang masuk langsung, penjualan, kategori, pemasok, gudang, dan akun. |
| 1 file logis menengah | PO dengan kepala pesanan, detail multi-item, dan informasi persetujuan. |

Status aktif dan reset kata sandi dihitung dalam aksi ubah yang menyimpannya. Pembuatan Admin awal dihitung terpisah karena berjalan sebelum sesi login dan menetapkan peran Admin otomatis. Keluar dihitung sebagai perubahan sesi yang diminta pengguna. Total sementara keranjang, detail yang dibuka dari daftar, serta kepala dan rincian satu dokumen dihitung bersama proses atau kelompok induknya. Saldo per gudang, penerimaan berdasarkan PO, dan PDF berada di tahap berikutnya.

### RCAF

| Faktor | Nilai | Dasar |
| --- | ---: | --- |
| Backup dan recovery | 0 | Penyimpanan lokal tanpa alur backup pada versi demo. |
| Komunikasi data | 0 | Aplikasi beroperasi offline. |
| Pemrosesan terdistribusi | 0 | Perhitungan berlangsung pada satu perangkat. |
| Kebutuhan kinerja | 1 | Volume demo dan operasi toko kecil. |
| Lingkungan operasional | 1 | Android dengan satu basis data lokal. |
| Pengetahuan pengembang | 3 | Flutter, transaksi SQLite, migrasi, dan autentikasi lokal. |
| Pemutakhiran file master | 2 | Produk, kategori, pemasok, gudang, dan akun memiliki aturan perubahan. |
| Instalasi | 1 | Satu APK dengan pembuatan atau migrasi basis data. |
| Kompleksitas fungsi | 3 | Penjualan dan PO multi-item, pengelolaan akun, serta daftar dengan rincian. |
| Pemrosesan data | 3 | Validasi stok, peran, revisi PO, dan transaksi atomik. |
| Penggunaan kembali | 1 | Kontrak repository dan komponen form dipakai kembali. |
| Variasi organisasi pelanggan | 0 | Satu organisasi dengan peran tetap. |
| Perubahan dan fleksibilitas | 2 | Master dapat diubah, draf memakai revisi, dan migrasi menjaga data lama. |
| Kemudahan penggunaan | 3 | Menu menurut peran, validasi input, pencarian, dan status transaksi terlihat. |
| **Total RCAF** | **20** | **Faktor penyesuaian 0,85** |

**FP = CFP × (0,65 + 0,01 × RCAF) = 146 × 0,85 = 124,10 FP.** Angka ini memperkirakan ukuran fungsi pada versi demo. Hasil pengujian berikut menjelaskan perilaku yang diperiksa.

## 2. Hasil pengujian

| Pemeriksaan | Hasil aktual |
| --- | --- |
| `flutter analyze --no-pub` | Selesai tanpa temuan. |
| Tes lokal Flutter | 28 lulus. |
| Integrasi Android | Tiga skenario lulus untuk Purchase Order, akun dan hak akses, serta barang masuk, penjualan, dan riwayat versi awal. Alur PO juga lulus pada uji ulang kode akhir. |
| Draf PO dan validasi | Dua barang bernilai Rp100.000. Perubahan jumlah kopi dari 10 ke 11 unit menghasilkan Rp108.000 dengan nomor PO yang sama. Duplikat, barang atau pemasok nonaktif, dan nilai tidak sah ditolak pada uji repository. |
| Persetujuan dan persistensi | Persetujuan mengunci draf. PO dua barang senilai Rp108.000 tetap berstatus `APPROVED` setelah database dibuka ulang. Saldo stok tetap sama hingga ada transaksi barang masuk. |
| Migrasi | Akun dan master dari skema 4 tetap terbaca setelah upgrade ke skema 5. |

[Hasil UJI-14 dan UJI-15](pengujian.md#hasil-v2-04-purchase-order) · [Keluaran tes aktual](bukti/purchase-order.txt)

## 3. Understand 2.6 dan analisis kode

Materi pertemuan 14 slide 23 meminta Function Point dan Understand 2.6. Understand sudah terpasang dan dibuka dalam **mode Demo, Build 1270**. Materi menyebut versi 2.6 yang dirilis pada September 2010. Dashboard yang tampil berjudul **CMake - C++ Sample Project**. Analisis kode Dart Mini ERP dengan Understand masih belum dilakukan. Dart tidak tercantum dalam daftar bahasa yang didokumentasikan SciTools. [Bahasa yang didokumentasikan SciTools](https://documentation.scitools.com/help/getting-started/supported-languages.html) · [Riwayat rilis Understand](https://documentation.scitools.com/help/release-notes/version-releases.html) · [Catatan proyek](https://github.com/fahmief/mini-erp-flutter/issues/2)

Pada 14 Desember 2026, CLI instalasi tersebut melaporkan Build 1270. Percobaan `und create -db <proyek-uji.und> -local -languages dart` berhenti dengan kode 1 dan pesan `Error: dart is not a valid language. Parameter skipped.` Percobaan terbatas pada konfigurasi bahasa di proyek kosong.

**Demo alat.** Pada Dashboard Welcome, arahkan kursor ke grafik **Most Complex Functions** pada contoh CMake. Contoh `idToVersion` menampilkan kompleksitas siklomatik 193. Metrik ini menghitung jumlah jalur eksekusi yang independen dalam fungsi. Saat menjelaskan grafik, sebutkan bahwa nilainya berasal dari proyek contoh CMake. [Definisi Cyclomatic Complexity](https://documentation.scitools.com/help/metrics/cyclomatic-complexity-meaning.html)

Kode aplikasi pada commit demo terdiri dari **26 berkas Dart dan 4.770 baris fisik** dalam `lib/`, termasuk baris kosong dan komentar. Uji ulang dengan `flutter test --no-pub --coverage --reporter expanded` menghasilkan **28 tes lulus** dan cakupan **54,52%** atau 1.062 dari 1.948 baris yang tercatat oleh LCOV. Angka tersebut berasal dari suite lokal Flutter di Windows. Pengujian integrasi Android dilaporkan terpisah. [Bukti LCOV](bukti/cakupan-demo-pertemuan-14.info)

## 4. Rundown demo 4 menit

**Siapkan sebelum maju.** Jalankan APK pada emulator atau Android. Bila database masih kosong, buat Admin dan akun Pengadaan melalui **Menu akun → Akun pengguna**. Sebagai Admin, siapkan pemasok fiktif `SUP-DEMO`, produk `KOPI-01` dengan harga jual Rp12.000, serta `GULA-01` dengan harga jual Rp5.000. Gunakan produk yang sudah ada jika SKU tersebut telah terdaftar. Buat akun Gudang jika ingin menunjukkan akses baca PO yang disetujui.

1. **30 detik.** Sebutkan aplikasi Flutter Android dan tunjukkan produk serta pemasok yang disiapkan. Jelaskan bahwa demo mencakup pengadaan sampai persetujuan PO.
2. **90 detik.** Masuk sebagai Pengadaan. Buka **Purchase Order → Buat PO**. Pilih pemasok. Isi 10 kopi × Rp8.000 dan 5 gula × Rp4.000. Simpan draf Rp100.000. Buka lagi, ubah kopi menjadi 11 unit, dan tunjukkan total Rp108.000.
3. **45 detik.** Tekan **Setujui PO**, buka kembali detail, dan tunjukkan status **Disetujui**. Jika ada waktu, masuk sebagai Gudang untuk memperlihatkan daftar PO yang siap diterima.
4. **75 detik.** Tunjukkan 146 CFP, RCAF 20, dan hasil penyesuaian 124,10 FP. Perlihatkan log 28 tes lokal dan tiga skenario Android. Sampaikan status Understand 2.6 dan tutup dengan alur penerimaan berbasis PO sebagai tahap selanjutnya.

**Kalimat untuk menjelaskan batas demo.** “Di versi ini, PO berhenti pada persetujuan. Aplikasi akan menambah stok gudang setelah penerimaan barang dari PO diterapkan. Alur barang masuk langsung dan penjualan versi awal sudah bisa didemokan tersendiri.”

**Kalimat untuk menjelaskan Understand.** “Saya sudah memasang Understand Build 1270 dan bisa menunjukkan cara membaca metrik di contoh CMake. Untuk kode Dart Mini ERP, saya membawa hasil `flutter analyze`, jumlah baris, dan cakupan tes. Apakah saya boleh menggunakan alat analisis Dart untuk memenuhi bagian Understand 2.6 pada tugas?”
