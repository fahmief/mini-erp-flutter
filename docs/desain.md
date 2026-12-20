# Desain Mini ERP Toko Kecil

## Alur penggunaan dan sketsa layar

```mermaid
flowchart LR
    A[Tambah produk] --> B[Catat barang masuk]
    B --> C[Catat penjualan]
    B --> D[Lihat ringkasan stok]
    C --> D
    C --> E[Lihat riwayat penjualan]
```

Navigasi utama mengarah ke Produk, Stok, Penjualan, dan Riwayat. Operator membuka form Barang Masuk dari Stok.

| Layar | Susunan dan aksi utama |
| --- | --- |
| Produk | Kolom pencarian di atas daftar SKU, nama, dan harga. Tombol Tambah Produk membuka form. Ketuk baris untuk mengubah nama dan harga. |
| Stok | Daftar produk dengan sisa stok dan rincian jumlah masuk serta terjual. Tombol Barang Masuk membuka form penerimaan. |
| Barang masuk | Pilihan produk, angka jumlah masuk, dan tombol Simpan. Tampilkan kesalahan input di bawah kolom terkait. |
| Penjualan | Pemilih produk di atas keranjang. Tiap baris menampilkan nama, kuantitas, dan harga satuan. Bagian bawah menampilkan total dan tombol Simpan Penjualan. Jika stok kurang, tampilkan produk dan sisa stoknya. |
| Riwayat | Pemilih tanggal di atas daftar yang diurutkan dari transaksi terbaru. Ketuk nomor transaksi untuk melihat SKU, nama, kuantitas, dan harga satuan saat transaksi. |

Daftar menampilkan indikator saat memuat, pesan saat kosong, atau pesan galat dan aksi Coba Lagi ketika gagal. Form mempertahankan masukan jika penyimpanan gagal agar operator dapat memperbaiki data atau mencoba lagi.

## Arsitektur dan tech stack

```mermaid
flowchart LR
    V[View Flutter] --> VM[ViewModel]
    VM --> R[Kontrak repository]
    R --> S[Implementasi sqflite]
    S --> DB[(SQLite lokal)]
```

- **Target** adalah Android. Gunakan Flutter dan Dart dengan widget Material, serta Android Studio dan emulator untuk pengembangan di Windows.
- **View dan ViewModel** mengikuti pola pertemuan 13. View menangani tampilan dan input. ViewModel menyediakan state dan aksi dengan `ChangeNotifier`. View dapat mendengarkan perubahan dengan `ListenableBuilder`. [Panduan arsitektur Flutter](https://docs.flutter.dev/app-architecture/guide)
- **Model dan repository** memuat `Product`, `StockReceipt`, `Sale`, dan `SaleItem`. Objek `Sale` memiliki beberapa `SaleItem`. ViewModel menerima kontrak repository lewat konstruktor agar pengujian bisa memakai implementasi uji.
- **Penyimpanan** memakai SQLite melalui `sqflite`. `InventoryRepository` menangani produk, barang masuk, dan ringkasan stok. `SalesRepository` menangani penyimpanan penjualan dan riwayat. [SQLite pada Flutter](https://docs.flutter.dev/cookbook/persistence/sqlite)

## Skema database

```mermaid
erDiagram
    products ||--o{ stock_receipts : menerima
    products ||--o{ sale_items : terjual
    sales ||--|{ sale_items : memuat
```

| Tabel | Kolom inti dan batasan |
| --- | --- |
| `products` | `id` sebagai PK. `sku` unik dan sudah dinormalisasi, `name` wajib diisi, `selling_price` bilangan bulat rupiah positif. |
| `stock_receipts` | `id` sebagai PK, `product_id` sebagai FK ke `products`, `quantity` bilangan bulat positif, dan `received_at`. |
| `sales` | `id` sebagai PK sekaligus nomor internal transaksi, serta `sold_at`. |
| `sale_items` | `id` sebagai PK, `sale_id` sebagai FK ke `sales`, dan `product_id` sebagai FK ke `products`. `quantity` dan `unit_price` bernilai positif. Pasangan `sale_id` dan `product_id` unik. |

Aktifkan pemeriksaan foreign key pada koneksi SQLite. Hitung stok dengan menjumlahkan barang masuk dan unit terjual per produk secara independen, lalu kurangi keduanya. Produk baru memakai nilai awal 0 untuk kedua jumlah itu. Simpan waktu sebagai milidetik sejak epoch. Filter riwayat memakai rentang awal hari terpilih hingga sebelum awal hari berikutnya dalam zona waktu perangkat.

Saat checkout, repository membaca stok dan harga aktual lalu menyimpan penjualan beserta semua detail dalam satu transaksi SQLite. Penyimpanan berhasil hanya jika jumlah tiap produk tersedia dan semua baris selesai ditulis. Harga satuan yang disimpan menjadi rujukan untuk riwayat. [Transaksi sqflite](https://pub.dev/packages/sqflite#transaction)

Riwayat memuat SKU dan nama dari `products` serta kuantitas dan harga satuan dari `sale_items`. ViewModel menyegarkan daftar ketika operator membuka tab atau mengganti tanggal.

Saat aplikasi membuka database versi 1, migrasi ke versi 2 menambahkan tabel `sales` dan `sale_items`. Aplikasi memakai kembali produk dan penerimaan yang sudah tercatat untuk menghitung saldo stok.
