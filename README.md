# Mini ERP Toko Kecil

Proyek mata kuliah Framework Aplikasi Berorientasi Objek. Satu operator toko memakai aplikasi Flutter di Android untuk mencatat barang masuk dan penjualan, lalu memeriksa sisa stok dan riwayat transaksi.

**Status proyek** · Fitur MVP dan Master Data tersedia. Produk, barang masuk, dan penjualan tersimpan di SQLite. Master Data mengelola kategori, pemasok, dan gudang. Ringkasan menampilkan jumlah masuk, terjual, dan sisa stok. Riwayat menampilkan transaksi pada tanggal yang dipilih.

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

Jika aplikasi versi sebelumnya masih aktif lewat `flutter run`, tekan `q` di terminal lalu jalankan aplikasi lagi. Pembukaan aplikasi memigrasikan SQLite ke skema 3. Produk lama mendapat kategori Umum, satuan Pcs, dan stok minimum 0. Produk, penerimaan, dan penjualan yang tersimpan tetap dapat dibaca.

Di layar **Produk**, buka **Master data** untuk menambah, mencari, mengubah, atau menonaktifkan kategori, pemasok, dan gudang. Pilih kategori, satuan, serta stok minimum saat mengisi form produk. Pengaturan status aktif ada di formulir ubah. [Tahap Master Data pada roadmap](docs/roadmap.md#lite-erp-flutter-versi-2)

Tambah produk dari tab **Produk**, lalu catat penerimaan di **Stok**. Di tab **Penjualan**, pilih **Tambah ke keranjang**, isi jumlah jual, lalu pilih **Simpan penjualan**. Aplikasi menampilkan nomor transaksi saat berhasil. Buka **Stok** untuk memeriksa jumlah terjual dan sisanya.

Buka **Riwayat** dan pilih tanggal. Ketuk nomor penjualan untuk melihat produk, kuantitas, dan harga satuan saat penjualan dicatat.

Jalankan `flutter analyze` dan `flutter test` untuk mengulang pemeriksaan lokal. Langkah uji pada emulator ada di [rencana pengujian](docs/pengujian.md).

`flutter build apk --debug` menghasilkan `build/app/outputs/flutter-apk/app-debug.apk`.

## Alur demo MVP

Gunakan emulator uji dengan data fiktif. Untuk mengulang demo pada database yang sudah berisi data, pakai SKU baru dan periksa transaksi untuk produk demo tersebut.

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
