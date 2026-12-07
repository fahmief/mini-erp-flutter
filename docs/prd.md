# PRD Mini ERP Toko Kecil

## Tujuan dan pengguna

Operator toko membutuhkan satu catatan yang menghubungkan barang masuk, penjualan, dan sisa stok. Setelah setiap penjualan tersimpan, operator bisa mengetahui jumlah barang yang masih tersedia dan menelusuri transaksi yang menguranginya.

MVP dirancang untuk satu operator di satu perangkat Android. Aplikasi menyimpan data di perangkat dan dapat dipakai offline. Skenario demo memakai data fiktif. Ketentuan platform, backend, dan penilaian mengikuti rubrik mata kuliah saat scope dikunci.

## Fitur dan kriteria penerimaan

| ID | Fitur | Kriteria penerimaan |
| --- | --- | --- |
| FR-01 | Master produk | Operator dapat menambah produk dengan SKU, nama, dan harga jual, mencari lewat SKU atau nama, serta mengubah nama dan harga. Aplikasi menolak SKU ganda setelah normalisasi. |
| FR-02 | Barang masuk | Operator memilih satu produk dan menyimpan jumlah masuk berupa bilangan bulat positif. Setelah penyimpanan berhasil, stok bertambah sesuai jumlah yang dimasukkan. |
| FR-03 | Penjualan | Operator dapat memasukkan beberapa produk dalam satu keranjang, melihat total rupiah, dan menyimpan satu transaksi. Aplikasi memeriksa stok setiap produk saat penyimpanan. Jika stok kurang atau penyimpanan gagal, stok dan riwayat tetap seperti sebelum percobaan. |
| FR-04 | Ringkasan stok | Operator dapat melihat SKU, nama, jumlah masuk, jumlah terjual, dan sisa stok tiap produk. Produk baru tampil dengan stok 0. Penjualan dan barang masuk yang sudah tersimpan tercermin pada ringkasan. |
| FR-05 | Riwayat penjualan | Operator dapat memilih tanggal dan melihat nomor transaksi, waktu, serta rincian produk, jumlah, dan harga satuan yang tersimpan. Riwayat tetap tersedia setelah aplikasi dibuka ulang. |

## Aturan bisnis

- SKU ditetapkan saat produk dibuat. Simpan SKU dalam huruf kapital dengan spasi di tepi dihapus. Nama wajib berisi teks dan harga jual berupa bilangan bulat rupiah lebih dari nol.
- Satu produk muncul dalam satu baris keranjang. Jika produk ditambahkan lagi, jumlahnya digabung sebelum validasi stok.
- Sisa stok dihitung dari total barang masuk dikurangi total unit yang terjual. Jika jumlah jual sama dengan stok, penjualan sah dan stok menjadi 0.
- Simpan harga satuan pada detail penjualan. Perubahan harga produk berlaku untuk transaksi berikutnya dan harga pada riwayat tetap sesuai transaksi asal.
- Simpan kepala transaksi dan seluruh detail penjualan dalam satu transaksi database. Tombol simpan dibuat tidak aktif selama proses penyimpanan.

## Kriteria selesai MVP

- Alur demo pada [README](../README.md) berjalan di emulator atau perangkat Android, termasuk penolakan stok kurang dan persistensi setelah aplikasi dibuka ulang.
- Setiap fitur MVP memenuhi kriteria penerimaannya dan memiliki bukti uji yang relevan. Catat hasil aktual, perangkat, commit yang diuji, dan bukti di laporan pengujian.
- Pengumpulan proyek menyertakan perhitungan Function Point berdasarkan scope akhir dan hasil analisis kode sesuai ketentuan pertemuan 14. Lihat [rencana pengujian](pengujian.md).

## Kandidat pengembangan setelah MVP

Login dan otorisasi, sinkronisasi antarperangkat, pengelolaan pemasok dan purchase order, retur, akuntansi, serta ekspor laporan.

Target pengadaan dan persediaan per gudang dibahas dalam [PRD Lite-ERP Flutter versi 2](v2/prd.md). Gunakan desain dan rencana uji versi 2 saat mengerjakan kebutuhan pada roadmap pengembangan tersebut.
