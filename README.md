# Mini ERP Toko Kecil

Proyek mata kuliah Framework Aplikasi Berorientasi Objek. Admin, Pengadaan, dan Gudang memakai aplikasi Flutter secara bergantian di satu perangkat Android untuk mengelola pembelian dan persediaan toko.

**Status proyek** · Lite-ERP versi 2 memiliki alur Purchase Order, penerimaan barang, stok dan mutasi per gudang, penjualan, PDF PO, serta riwayat penerimaan dan penjualan.

## Menjalankan aplikasi

Gunakan Flutter 3.50.2, Android SDK Platform 36, dan Android NDK 28.2.13676358. Build aplikasi juga memakai SDK Platform 34 untuk paket `printing`. Gradle dapat mengambilnya saat build pertama jika lisensi Android SDK sudah diterima. Jalankan perintah berikut dari terminal VS Code di folder proyek. Setelah menambahkan Flutter ke `PATH` Windows, buka ulang VS Code agar terminal memuatnya.

Jika belum ada emulator atau perangkat Android yang terhubung, nyalakan emulator proyek. Untuk nama emulator lain, lihat ID-nya dengan `flutter emulators`.

```powershell
flutter emulators --launch Mini_ERP_API_24
```

Tunggu sampai Android selesai menyala. Pastikan `flutter devices` menampilkan perangkat Android sebelum menjalankan aplikasi.

```powershell
flutter pub get
flutter devices
flutter run
```

Jika ada beberapa perangkat Android, pilih satu dengan menambahkan `-d` dan ID dari hasil `flutter devices`. ID perangkat yang sedang menyala bisa berbeda setiap kali emulator dibuka.

Jika aplikasi versi sebelumnya masih aktif lewat `flutter run`, tekan `q` di terminal lalu jalankan aplikasi lagi. Pembukaan aplikasi memigrasikan SQLite ke skema 6. Produk dari skema 1 atau 2 mendapat kategori Umum, satuan Pcs, dan stok minimum 0. Barang masuk dan penjualan versi awal dibawa ke kartu mutasi Gudang Utama dengan ID dan waktu asal.

Saat pertama kali membuka aplikasi dengan database tanpa akun, isi **Buat akun Admin** dengan nama, nama pengguna, dan kata sandi pribadi. Setelah masuk, pilih **Menu akun → Akun pengguna** untuk menambah akun Pengadaan dan Gudang, mengganti peran, atau mereset kata sandi. Pilih **Menu akun → Keluar** untuk berganti akun. [Peran pengguna](docs/v2/prd.md#peran-pengguna)

Sebagai Admin, buka **Produk → Master data** untuk mengelola kategori, pemasok, dan gudang. Pilih kategori, satuan, serta stok minimum saat mengisi form produk. Pengaturan status aktif ada di formulir ubah. [Roadmap versi 2](docs/roadmap.md#lite-erp-flutter-versi-2)

Masuk sebagai **Pengadaan**, ketuk ikon **Purchase Order** di bilah atas, lalu pilih **Buat PO**. Pilih satu pemasok, tanggal, dan isi jumlah serta harga beli tiap barang. Buka draf yang tersimpan untuk mengubah atau menyetujuinya. Admin dapat membaca semua PO. Gudang dapat membuka PO yang sudah disetujui.

Sebagai **Admin** atau **Pengadaan**, buka PO yang disetujui atau selesai, lalu pilih **Buka PDF PO**. Gunakan ikon cetak untuk membuka menu Android dan memilih **Simpan sebagai PDF**.

Masuk sebagai **Gudang** dan pilih PO yang disetujui. Tekan **Terima barang**, pilih gudang dan tanggal, lalu cocokkan jumlah fisik setiap barang. Setelah tersimpan, tampil nomor GR dan PO berubah ke **Selesai**.

Sebagai **Admin**, pilih gudang pada tab **Penjualan**, tambahkan produk ke keranjang, lalu pilih **Simpan penjualan**. Buka **Stok** dan pilih gudang yang sama untuk melihat jumlah masuk, terjual, dan sisa. Ketuk produk untuk membuka kartu mutasinya.

Buka **Riwayat** dan pilih tanggal. Tiap transaksi menunjukkan gudang asal. Ketuk nomor penjualan untuk melihat produk, kuantitas, dan harga satuan saat penjualan dicatat.

Admin dan Gudang dapat membuka **Riwayat penerimaan** dari ikon laporan di bilah atas. Gunakan rentang tanggal dan filter gudang untuk menemukan GR dan rincian barang yang diterima dari PO.

Jalankan `flutter analyze` dan `flutter test` untuk mengulang pemeriksaan lokal. Langkah uji pada emulator ada di [rencana pengujian](docs/pengujian.md).

`flutter build apk --debug` menghasilkan `build/app/outputs/flutter-apk/app-debug.apk`.

## Alur demo

Gunakan akun dan produk fiktif pada emulator uji. Pada database yang sudah berisi transaksi, buat SKU baru untuk memudahkan pemeriksaan saldo.

1. Sebagai Admin, siapkan satu pemasok, Gudang Cadangan, Kopi Bubuk dengan harga jual Rp12.000 dan minimum 8 unit, serta Gula.
2. Sebagai Pengadaan, buat PO 10 kopi × Rp8.000 dan 5 gula × Rp4.000, lalu setujui. Buka PDF dan periksa total Rp100.000.
3. Sebagai Gudang, terima seluruh barang ke Gudang Utama. Periksa 10 kopi dan 5 gula pada Stok. Gudang Cadangan bersisa 0.
4. Sebagai Admin, jual 3 kopi dengan total Rp36.000 dari Gudang Utama. Stok kopi tersisa 7 dan ditandai karena kurang dari minimum 8. Coba jual 8 kopi dari gudang yang sama atau 1 kopi dari Gudang Cadangan untuk melihat penolakan.
5. Tutup lalu buka kembali aplikasi. Periksa satu mutasi masuk dan satu mutasi keluar untuk kopi, gudang asal penjualan, dan rincian GR pada riwayat penerimaan.

## Dokumen proyek

| Dokumen | Isi |
| --- | --- |
| [PRD](docs/prd.md) | Pengguna, scope, aturan bisnis, dan kriteria penerimaan |
| [Desain v0.2.0](docs/v2/desain.md) · [PDF desain](docs/v2/Desain-Mini-ERP-Toko-v0.2.0.pdf) | Aktor, arsitektur, HIPO, flowchart, ERD SQLite, dan class diagram berdasarkan implementasi |
| [Rencana pengujian](docs/pengujian.md) | Function Point MVP, pemeriksaan Understand 2.6, dan skenario uji Flutter |
| [Evaluasi dan demo](docs/evaluasi.md) | Hasil uji akhir, bukti Android, dan versi APK demo |
| [Lite-ERP versi 2](docs/v2/prd.md) | Master Data serta rancangan pengadaan, penerimaan, peran, penjualan, dan stok per gudang |
| [Evaluasi Pertemuan 14 versi akhir](docs/v2/evaluasi.md) | Function Point V2, hasil tes, pemeriksaan Understand, dan skenario demo pengumpulan |
| [Roadmap dan alur GitHub](docs/roadmap.md) | Milestone, backlog issue, dan cara mencatat progres |
| [Panduan agen](AGENTS.md) | Rujukan kerja untuk coding agent di repo |

## Progres di GitHub

Lihat [issue proyek](https://github.com/fahmief/mini-erp-flutter/issues) untuk pekerjaan, bukti uji, dan status analisis Understand 2.6. Langkah per tahap ada di [roadmap](docs/roadmap.md).
