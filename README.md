# Mini ERP Toko Kecil

Proyek mata kuliah Framework Aplikasi Berorientasi Objek. Admin, Pengadaan, dan Gudang memakai aplikasi Flutter secara bergantian di satu perangkat Android untuk mengelola pembelian dan persediaan toko.

**Status proyek** · Fitur MVP, Master Data, Login, dan Purchase Order tersedia. Petugas Pengadaan dapat membuat, mengubah, dan menyetujui pesanan multi-item.

## Menjalankan aplikasi

Gunakan Flutter 3.50.2, Android SDK Platform 36, dan Android NDK 28.2.13676358. Jalankan perintah berikut dari terminal VS Code di folder proyek. Setelah menambahkan Flutter ke `PATH` Windows, buka ulang VS Code agar terminal memuatnya.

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

Jika aplikasi versi sebelumnya masih aktif lewat `flutter run`, tekan `q` di terminal lalu jalankan aplikasi lagi. Pembukaan aplikasi memigrasikan SQLite ke skema 5. Produk dari skema 1 atau 2 mendapat kategori Umum, satuan Pcs, dan stok minimum 0. Data master, akun, penerimaan, dan penjualan yang sudah tersimpan bisa dibuka setelah masuk.

Saat pertama kali membuka aplikasi dengan database tanpa akun, isi **Buat akun Admin** dengan nama, nama pengguna, dan kata sandi pribadi. Setelah masuk, pilih **Menu akun → Akun pengguna** untuk menambah akun Pengadaan dan Gudang, mengganti peran, atau mereset kata sandi. Pilih **Menu akun → Keluar** untuk berganti akun. [Peran pengguna](docs/v2/prd.md#peran-pengguna)

Sebagai Admin, buka **Produk → Master data** untuk mengelola kategori, pemasok, dan gudang. Pilih kategori, satuan, serta stok minimum saat mengisi form produk. Pengaturan status aktif ada di formulir ubah. [Roadmap versi 2](docs/roadmap.md#lite-erp-flutter-versi-2)

Masuk sebagai **Pengadaan**, ketuk ikon **Purchase Order** di bilah atas, lalu pilih **Buat PO**. Pilih satu pemasok, tanggal, dan isi jumlah serta harga beli tiap barang. Buka draf yang tersimpan untuk mengubah atau menyetujuinya. Admin dapat membaca semua PO. Gudang dapat membuka PO yang sudah disetujui.

Tambah produk dari tab **Produk**, lalu catat penerimaan di **Stok**. Di tab **Penjualan**, pilih **Tambah ke keranjang**, isi jumlah jual, lalu pilih **Simpan penjualan**. Aplikasi menampilkan nomor transaksi saat berhasil. Buka **Stok** untuk memeriksa jumlah terjual dan sisanya.

Buka **Riwayat** dan pilih tanggal. Ketuk nomor penjualan untuk melihat produk, kuantitas, dan harga satuan saat penjualan dicatat.

Jalankan `flutter analyze` dan `flutter test` untuk mengulang pemeriksaan lokal. Langkah uji pada emulator ada di [rencana pengujian](docs/pengujian.md).

`flutter build apk --debug` menghasilkan `build/app/outputs/flutter-apk/app-debug.apk`.

## Alur demo MVP

Masuk sebagai Admin di emulator uji dan gunakan data fiktif. Untuk mengulang demo pada database yang sudah berisi data, pakai SKU baru dan periksa transaksi untuk produk demo tersebut.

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
| [Rencana pengujian](docs/pengujian.md) | Function Point MVP, pemeriksaan Understand 2.6, dan skenario uji Flutter |
| [Evaluasi dan demo](docs/evaluasi.md) | Hasil uji akhir, bukti Android, dan versi APK demo |
| [Lite-ERP versi 2](docs/v2/prd.md) | Master Data serta rancangan pengadaan, penerimaan, peran, penjualan, dan stok per gudang |
| [Roadmap dan alur GitHub](docs/roadmap.md) | Milestone, backlog issue, dan cara mencatat progres |
| [Panduan agen](AGENTS.md) | Rujukan kerja untuk coding agent di repo |

## Progres di GitHub

Lihat [issue proyek](https://github.com/fahmief/mini-erp-flutter/issues) untuk pekerjaan, bukti uji, dan status analisis Understand 2.6. Langkah per tahap ada di [roadmap](docs/roadmap.md).
