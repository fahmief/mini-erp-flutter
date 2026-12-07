# PRD Lite-ERP Flutter Versi 2

## Tujuan

Petugas pengadaan membuat pesanan pembelian ke pemasok. Petugas gudang menerima barang berdasarkan pesanan yang disetujui dan memeriksa stok per lokasi. Admin dapat mencatat penjualan dan menelusuri pengurangan stok dari gudang asal.

Rancangan ini mengadaptasi matriks MIMO, proses pengadaan, dan ERD dari dokumen UTS *Mini ERP Matkul Framework OOP*. Dasar implementasinya adalah aplikasi Android yang sudah mencatat produk, stok, penjualan, dan riwayat. [PRD dan fitur versi awal](../prd.md) · [Bukti evaluasi versi awal](../evaluasi.md)

## Ruang lingkup

Flutter dan Dart menjalankan aplikasi pada satu perangkat Android. SQLite menyimpan data bersama untuk akun yang memakai perangkat secara bergantian. Satu pesanan pembelian atau *Purchase Order* (PO) selesai setelah satu penerimaan lengkap atau *Goods Receipt* (GR) pada satu gudang. Sistem dapat mencatat gudang berbeda pada PO yang berbeda.

Tahap ini mencakup alur pengadaan dari pemesanan hingga penerimaan barang, serta penjualan yang mengurangi stok. Penerimaan parsial, persetujuan berjenjang, transfer antargudang, invoice, pembayaran, retur, dan sinkronisasi antarperangkat masuk pengembangan lanjutan.

## Peran pengguna

| Peran | Aksi |
| --- | --- |
| Admin | Mengelola akun, produk, kategori, pemasok, dan gudang. Mencatat penjualan serta melihat PO, GR, stok, mutasi, dan laporan. |
| Petugas Pengadaan | Membuat dan mengubah draf PO, menyetujui PO, mencetak PO, serta melihat data pemasok, produk, dan stok yang dibutuhkan untuk pemesanan. |
| Petugas Gudang | Membuka PO yang siap diterima, mencatat GR, dan melihat stok, mutasi, serta riwayat penerimaan. |

Aksi tulis mengikuti peran pengguna yang sedang login. Saat pertama kali membuka database baru atau hasil migrasi yang belum memiliki akun, pengguna menyiapkan akun admin. Admin dapat membuat akun petugas untuk demo dengan data fiktif.

## MIMO

| Bagian | Cakupan |
| --- | --- |
| Master | Akun dan peran, pemasok, gudang, kategori, produk, satuan, dan stok minimum. |
| Input | Form PO multi-item, penerimaan dari PO, serta keranjang penjualan dengan pilihan gudang. |
| Process | Transisi status PO, validasi penerimaan lengkap, pencatatan mutasi stok, dan validasi jumlah jual per gudang. |
| Output | Dokumen PDF PO, ringkasan stok per gudang, kartu mutasi, riwayat penerimaan, dan riwayat penjualan. |

## Kebutuhan fungsional

| ID | Fitur | Kriteria penerimaan versi 2 |
| --- | --- | --- |
| FR-01 | Produk | Admin menambah, mencari, dan mengubah produk beserta kategori, satuan, harga jual, dan stok minimum. SKU hasil normalisasi unik. Produk yang dipakai pada transaksi dapat dinonaktifkan dengan identitas historisnya tetap dapat dirujuk. |
| FR-02 | Barang masuk | Penerimaan yang berhasil menambah jumlah masuk pada produk dan gudang yang dipilih. Setiap penerimaan baru berasal dari PO sesuai FR-09. |
| FR-03 | Penjualan | Admin memilih satu gudang dan menyimpan penjualan multi-item. Setiap jumlah jual diperiksa terhadap stok di gudang tersebut. Penjualan, detail, dan mutasi keluar tersimpan bersama. |
| FR-04 | Ringkasan stok | Ringkasan per gudang menampilkan jumlah masuk, jumlah keluar, dan sisa tiap produk. Produk tanpa mutasi tampil dengan sisa 0. Tandai produk jika sisa di gudang lebih kecil dari stok minimum. |
| FR-05 | Riwayat penjualan | Operator yang berhak melihat transaksi menurut hari. Detail menampilkan gudang asal, produk, kuantitas, dan harga jual satuan saat transaksi. |
| FR-06 | Master pengadaan | Admin membuat, mencari, mengubah, dan mengaktifkan atau menonaktifkan pemasok, gudang, dan kategori. Kode pemasok dan gudang unik setelah dinormalisasi. Nama kategori unik setelah spasi di tepi dan kapitalisasi diseragamkan. |
| FR-07 | Login dan hak akses | Akun aktif dapat login dan keluar. Aksi di luar perannya ditolak sebelum menulis data. Admin dapat membuat akun petugas, mengubah peran, mereset kata sandi, dan menonaktifkan akun. Aplikasi menjaga setidaknya satu admin aktif agar pengelolaan akun tetap tersedia. |
| FR-08 | Siklus PO | Petugas pengadaan membuat PO untuk satu pemasok dengan minimal satu baris produk, kuantitas, dan harga beli satuan. Draf dapat dibuka dan diedit. Persetujuan mengubah `DRAFT` menjadi `APPROVED` dan mengunci pemasok, tanggal, serta detail pesanan. |
| FR-09 | Penerimaan PO | Petugas gudang memilih PO berstatus `APPROVED`, gudang, tanggal terima, dan jumlah fisik tiap baris. Jumlah fisik harus sama dengan jumlah pesanan di semua baris. Penyimpanan membuat satu GR, mutasi masuk untuk setiap baris, dan status `COMPLETED` dalam satu transaksi. Percobaan ulang menampilkan bahwa PO sudah diterima. |
| FR-10 | Kartu mutasi | Pengguna yang berhak dapat memilih produk dan gudang untuk menelusuri waktu, arah, jumlah, dan dokumen asal setiap mutasi. Ringkasan stok dan validasi penjualan memakai saldo dari catatan mutasi yang sama. |
| FR-11 | Laporan pengadaan | Admin atau petugas pengadaan dapat membuka atau menyimpan PDF PO yang sudah disetujui. Admin atau petugas gudang dapat melihat riwayat GR menurut rentang tanggal dan gudang, beserta nomor PO dan rincian barang. |

## Aturan bisnis

- Gunakan jumlah bulat positif dalam satuan yang tertera pada produk. Harga beli di PO dan harga jual di penjualan dicatat sebagai bilangan bulat rupiah positif. Harga beli suatu PO berasal dari masukan petugas pengadaan, dan harga jual berasal dari master pada saat penjualan dicatat.
- Satu produk muncul paling banyak satu kali pada tiap PO dan penjualan. Keranjang penjualan menggabungkan jumlah bila produk yang sama dipilih lagi.
- PO bergerak dari `DRAFT` ke `APPROVED` lalu `COMPLETED`. Pemasok dan produk yang dipilih untuk PO baru berasal dari master aktif. Penerimaan membaca produk dari PO yang disetujui dan memilih gudang penerima aktif.
- Dokumen dan baris transaksi memakai nomor unik serta referensi tetap. Ubah status master untuk mengatur ketersediaannya pada transaksi baru. Riwayat tetap bisa menampilkan transaksi yang memakai master nonaktif.
- Hitung sisa sebagai total mutasi masuk dikurangi total mutasi keluar untuk pasangan produk dan gudang. Penjualan yang melebihi saldo gudang terpilih ditolak sebelum transaksi berhasil disimpan.

## Skenario demo

1. Siapkan akun Admin, Pengadaan, dan Gudang, lalu isi pemasok fiktif, Kopi Bubuk, Gula, Gudang Utama, dan Gudang Cadangan. Setel stok minimum kopi ke 8 unit.
2. Sebagai Pengadaan, buat PO berisi 10 kopi seharga Rp8.000 per unit dan 5 gula seharga Rp4.000 per unit. Total PO Rp100.000. Setujui PO dan buka PDF-nya.
3. Sebagai Gudang, terima seluruh barang ke Gudang Utama. PO menjadi `COMPLETED`. Ringkasan Gudang Utama menunjukkan 10 kopi dan 5 gula, sementara kedua produk di Gudang Cadangan bersisa 0.
4. Sebagai Admin, jual 3 kopi seharga Rp12.000 per unit dari Gudang Utama. Sisa 7 kopi. Percobaan menjual 8 kopi dari Gudang Utama dan 1 kopi dari Gudang Cadangan ditolak.
5. Buka ulang APK dan periksa PO, GR, ringkasan, mutasi, dan riwayat penjualan. Cocokkan satu penerimaan dan satu penjualan pada data demo.

## Kriteria selesai

Fitur memenuhi skenario penerimaan, database lama dapat dimigrasikan, dan alur demo berjalan pada APK Android. Laporan pertemuan 14 menyertakan Function Point scope versi 2, hasil uji aktual, bukti yang bisa ditelusuri ke commit, serta status analisis Understand 2.6. [Rancangan implementasi](desain.md) · [Rencana pengujian](pengujian.md)
