# Evaluasi Pertemuan 14 Lite-ERP Versi 2

Versi 0.2.0 menjalankan pengadaan sampai penerimaan barang, stok per gudang, penjualan, dan laporan. Perhitungan memakai fungsi yang tersedia pada versi akhir. [Ruang lingkup](prd.md) · [Rencana uji](pengujian.md) · [Baseline demo V2-04](demo-pertemuan-14.md)

## Function Point

Batas sistem adalah aplikasi Flutter Android dan penyimpanan SQLite yang dikelola aplikasi. Bobot dan skala mengikuti materi pertemuan 14 slide 10–12. Kompleksitas ditaksir dari kelompok data yang terlibat, validasi, dan informasi yang dilihat pengguna.

| Komponen | Sederhana | Menengah | Kompleks | CFP |
| --- | ---: | ---: | ---: | ---: |
| Input | 12 × 3 | 6 × 4 | 0 × 6 | 60 |
| Output | 0 × 4 | 2 × 5 | 0 × 7 | 10 |
| Query online | 5 × 3 | 4 × 4 | 0 × 6 | 31 |
| File logis | 7 × 7 | 2 × 10 | 0 × 15 | 69 |
| Interface eksternal | 0 × 5 | 0 × 7 | 0 × 10 | 0 |
| **Total** | | | | **170** |

| Komponen | Fungsi yang dihitung |
| --- | --- |
| 12 input sederhana | Tambah dan ubah produk, kategori, pemasok, dan gudang (8). Siapkan Admin pertama, buat akun, masuk, serta keluar (4). |
| 6 input menengah | Ubah akun, buat draf PO, ubah draf PO, setujui PO, terima barang dari PO, dan simpan penjualan multi-item dari satu gudang. |
| 2 output menengah | Ringkasan stok dengan kalkulasi per gudang dan PDF PO dengan subtotal serta total dari detail pesanan. |
| 5 query sederhana | Cari produk, kategori, pemasok, dan gudang, serta lihat daftar akun. |
| 4 query menengah | Daftar dan detail PO, riwayat GR menurut tanggal dan gudang, kartu mutasi per produk dan gudang, serta riwayat penjualan menurut hari dan detailnya. |
| 7 file logis sederhana | Produk, kategori, pemasok, gudang, akun, penjualan, dan mutasi stok. |
| 2 file logis menengah | PO dengan baris produk dan informasi persetujuan, serta GR dengan kepala penerimaan dan detail yang merujuk PO. |

Status aktif dan reset kata sandi masuk dalam aksi ubah. Barang masuk baru dihitung sebagai GR. Data barang masuk lama ditelusuri melalui kartu mutasi yang sudah dihitung. SQLite lokal dan keluaran PDF tidak menambah interface eksternal karena aplikasi tidak membaca atau menyinkronkan kelompok data yang dikelola sistem lain.

| Faktor RCAF | Nilai | Dasar penilaian |
| --- | ---: | --- |
| Backup dan recovery | 0 | Penyimpanan lokal tanpa alur backup aplikasi. |
| Komunikasi data | 0 | Alur transaksi berjalan offline. |
| Pemrosesan terdistribusi | 0 | Pemrosesan berlangsung pada satu perangkat. |
| Kebutuhan kinerja | 1 | Aplikasi ditujukan untuk operasi toko kecil. |
| Lingkungan operasional | 1 | Android dan satu basis data lokal. |
| Pengetahuan pengembang | 3 | Flutter, SQLite, migrasi, dan akun lokal. |
| Pemutakhiran file master | 2 | Lima kelompok master memiliki aturan perubahan. |
| Instalasi | 1 | Satu APK membuat atau memigrasikan basis data. |
| Kompleksitas fungsi | 4 | Siklus PO hingga GR, penjualan per gudang, riwayat, dan PDF. |
| Pemrosesan data | 4 | Validasi jumlah fisik dan saldo, mutasi, migrasi, dan transaksi atomik. |
| Penggunaan kembali | 1 | Kontrak repository dan komponen form dipakai kembali. |
| Variasi organisasi pelanggan | 0 | Satu organisasi dengan peran tetap. |
| Perubahan dan fleksibilitas | 2 | Data master dapat diubah dan dokumen lama dipertahankan. |
| Kemudahan penggunaan | 3 | Menu sesuai peran, validasi di form, status PO, dan filter laporan. |
| **Total** | **22** | **Faktor penyesuaian 0,87** |

**FP = 170 × (0,65 + 0,01 × 22) = 147,90 FP.** Angka ini memperkirakan ukuran fungsi dalam cakupan versi 2.

## Pemeriksaan Understand

Understand Build 1270 berhasil dibuka dalam mode Demo. Konfigurasi bahasa `dart` ditolak oleh CLI versi itu. Hasil analisis untuk Flutter memakai analyzer Dart, metrik baris sumber, dan cakupan tes. Materi kuliah menyebut Understand 2.6. Evaluasi ini mencatat pengujian aplikasi yang benar-benar dijalankan. [Hasil pemeriksaan Build 1270](demo-pertemuan-14.md#3-understand-26-dan-analisis-kode) · [Daftar bahasa SciTools](https://documentation.scitools.com/help/getting-started/supported-languages.html)

## Demo pengumpulan

1. Siapkan akun Admin, Pengadaan, dan Gudang, dua gudang, satu pemasok, serta Kopi Bubuk dan Gula dengan data fiktif. Atur stok minimum kopi 8 unit dan harga jualnya Rp12.000.
2. Masuk sebagai Pengadaan. Buat PO berisi 10 kopi × Rp8.000 dan 5 gula × Rp4.000. Setujui dan buka PDF bernilai Rp100.000.
3. Masuk sebagai Gudang. Terima 10 kopi dan 5 gula ke Gudang Utama. Buka riwayat GR dan tunjukkan nomor PO serta kedua baris. Gudang Cadangan tetap kosong.
4. Masuk sebagai Admin. Jual 3 kopi dari Gudang Utama dengan total Rp36.000. Periksa stok sisa 7, tanda stok minimum, dan dua mutasi kopi. Coba menjual 8 unit dari Gudang Utama atau 1 unit dari Gudang Cadangan.
5. Buka ulang aplikasi. Periksa kembali status Selesai, riwayat GR, saldo Gudang Utama, dan riwayat penjualan sebelum menunjukkan hasil Function Point dan bukti pengujian.
