# Desain Lite-ERP Flutter Versi 2

## Arsitektur

Flutter dan Material menangani antarmuka Android. Dart menjalankan aturan bisnis. SQLite melalui `sqflite` menyimpan akun lokal, master, dokumen transaksi, dan mutasi. Pembuatan PDF memakai data PO yang sudah disetujui.

| Lapisan | Tanggung jawab |
| --- | --- |
| View | Menampilkan daftar, status, form, dan pesan validasi. Menu ditampilkan sesuai peran sesi. |
| ViewModel | Memuat state layar dan meneruskan aksi pengguna. Kontrak repository masuk melalui konstruktor agar unit test dapat mengganti penyimpanan. |
| Model dan layanan | Menyatakan nilai bisnis seperti `PurchaseOrderStatus` dan `UserRole`. Layanan memeriksa peran, aturan transisi, dan kelengkapan input. |
| Repository SQLite | Memuat dan menyimpan seluruh kelompok data. Pemeriksaan yang bergantung pada status PO atau saldo terbaru dilakukan pada transaksi SQLite yang sama dengan penyimpanannya. |

Gunakan koneksi dari `openErpDatabase` untuk modul dalam aplikasi. Perintah penerimaan dan penjualan memakai objek transaksi untuk semua operasi di dalam callback. [Transaksi dan versioning sqflite](https://pub.dev/packages/sqflite#transaction)

## HIPO

```mermaid
flowchart TD
    APP["Lite-ERP Flutter"]
    APP --> M["Master dan akses"]
    APP --> P["Pengadaan"]
    APP --> I["Persediaan"]
    APP --> S["Penjualan"]
    APP --> R["Laporan"]
    M --> M1["Kelola akun, kategori, produk, pemasok, gudang"]
    P --> P1["Buat dan setujui PO"]
    P --> P2["Catat penerimaan dari PO"]
    I --> I1["Baca saldo dan kartu mutasi per gudang"]
    S --> S1["Simpan penjualan dari satu gudang"]
    R --> R1["PDF PO dan riwayat penerimaan atau penjualan"]
```

| Modul | Masukan | Proses | Keluaran |
| --- | --- | --- | --- |
| Pengadaan | Pemasok, tanggal PO, baris produk, kuantitas, harga beli | Validasi master aktif, hitung total, dan setujui draf | PO dengan nomor, rincian, dan status |
| Penerimaan | PO disetujui, gudang, tanggal terima, dan jumlah fisik | Cocokkan setiap baris dengan PO, simpan GR dan mutasi masuk, lalu selesaikan status PO | Bukti GR, PO selesai, saldo bertambah |
| Penjualan | Gudang dan keranjang | Validasi saldo gudang dan catat harga jual, penjualan, serta mutasi keluar | Transaksi penjualan dan saldo berkurang |
| Laporan | Nomor PO atau filter gudang, produk, dan tanggal | Baca dokumen terkunci atau proyeksi dari transaksi | PDF PO, ringkasan stok, kartu mutasi, serta riwayat |

## Alur antarmuka

| Layar | Aksi utama |
| --- | --- |
| Login | Masuk dengan akun lokal. Pada pemakaian pertama, siapkan akun Admin. Saat keluar atau membuka aplikasi dari awal, tampilkan login. |
| Master | Admin mengelola Produk, Kategori, Pemasok, dan Gudang. Menu akun membuka daftar pengguna dengan form tambah dan ubah. Petugas Pengadaan dapat membaca daftar pemasok. |
| PO | Petugas Pengadaan memfilter daftar menurut status atau pemasok, membuat pesanan, mengubah draf, lalu menyetujui melalui detail. Detail menampilkan status, total, dan aksi PDF untuk PO yang sudah disetujui. |
| Penerimaan | Petugas Gudang membuka PO yang siap diterima, memilih gudang dan tanggal terima, lalu mencocokkan jumlah fisik semua baris. Setelah berhasil, tampilkan nomor GR dan status PO. |
| Stok | Pengguna memilih gudang. Ringkasan menampilkan masuk, keluar, sisa, dan tanda stok minimum. Ketuk produk untuk melihat kartu mutasi beserta dokumen asalnya. |
| Penjualan | Admin memilih gudang sebelum mengisi keranjang. Tampilkan harga, jumlah, dan stok tiap baris. Setelah disimpan, tampilkan nomor transaksi. |
| Riwayat | Riwayat penjualan memakai filter hari dan menampilkan gudang asal. Riwayat penerimaan memakai rentang tanggal dan filter gudang. |

## Siklus PO dan transaksi

```mermaid
stateDiagram-v2
    [*] --> DRAFT: Simpan PO
    DRAFT --> APPROVED: Setujui dan kunci isi
    APPROVED --> COMPLETED: Simpan penerimaan lengkap
    COMPLETED --> [*]
```

- **Persetujuan.** Validasi draf dan baris pesanan dari data terbaru. Catat akun dan waktu persetujuan. Bekukan data cetak yang dipakai PDF, termasuk kode dan nama pemasok, SKU, nama produk, satuan, jumlah, dan harga beli.
- **Penerimaan.** Baca PO dan gudang dalam transaksi. Pastikan status `APPROVED`, gudang aktif, dan setiap baris PO memiliki jumlah fisik yang sama. Simpan kepala GR, baris penerimaan, dan masing-masing mutasi `IN`, lalu ubah status PO secara bersyarat. Batasan unik pada referensi PO mengunci satu GR per PO. Kegagalan satu penulisan membatalkan seluruh aksi.
- **Penjualan.** Baca saldo ledger untuk gudang terpilih dalam transaksi. Jika jumlah jual tersedia, simpan kepala, detail dengan harga jual saat itu, dan satu mutasi `OUT` per baris. Pemeriksaan saldo dan penulisan selesai dalam satu transaksi.
- **Otorisasi.** Aksi tulis memakai akun sesi aktif dan diperiksa oleh layanan. Simpan hash kata sandi dengan salt. Aplikasi mengakhiri sesi saat keluar, dan akun nonaktif ditolak saat login atau mencoba aksi.

## ERD target

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : mengelompokkan
    SUPPLIERS ||--o{ PURCHASE_ORDERS : pemasok
    USERS ||--o{ PURCHASE_ORDERS : membuat
    PURCHASE_ORDERS ||--|{ PURCHASE_ORDER_ITEMS : memuat
    PRODUCTS ||--o{ PURCHASE_ORDER_ITEMS : dipesan
    PURCHASE_ORDERS ||--o| GOODS_RECEIPTS : diterima
    USERS ||--o{ GOODS_RECEIPTS : mencatat
    WAREHOUSES ||--o{ GOODS_RECEIPTS : menerima
    GOODS_RECEIPTS ||--|{ GOODS_RECEIPT_ITEMS : memuat
    PURCHASE_ORDER_ITEMS ||--o| GOODS_RECEIPT_ITEMS : dicocokkan
    WAREHOUSES ||--o{ SALES : asal
    USERS |o--o{ SALES : mencatat
    SALES ||--|{ SALE_ITEMS : memuat
    PRODUCTS ||--o{ SALE_ITEMS : dijual
    PRODUCTS ||--o{ STOCK_MOVEMENTS : bergerak
    WAREHOUSES ||--o{ STOCK_MOVEMENTS : lokasi
    GOODS_RECEIPT_ITEMS |o--|| STOCK_MOVEMENTS : asal_masuk
    SALE_ITEMS |o--|| STOCK_MOVEMENTS : asal_keluar
    STOCK_RECEIPTS |o--|| STOCK_MOVEMENTS : asal_migrasi
    PRODUCTS ||--o{ STOCK_RECEIPTS : riwayat_awal
```

| Data | Kunci dan batasan |
| --- | --- |
| `users`, `categories`, `suppliers`, `warehouses` | ID, atribut master dan status aktif. Username, nama kategori, kode pemasok, dan kode gudang unik setelah normalisasi. Pemasok menyimpan kontak dan alamat, gudang menyimpan lokasi. |
| `products` | SKU unik, referensi kategori, satuan, harga jual positif, dan stok minimum nol atau lebih. |
| `purchase_orders`, `purchase_order_items` | Nomor PO unik, pemasok, pembuat, persetujuan, tanggal, serta status. Satu baris per kombinasi PO dan produk. Kuantitas dan harga beli positif. Total dihitung dari detail. |
| `goods_receipts`, `goods_receipt_items` | Nomor GR unik, referensi PO unik, gudang, akun penerima, dan tanggal penerimaan. Setiap detail menunjuk satu baris dari PO yang sama, dengan kuantitas fisik tersimpan. |
| `sales`, `sale_items` | Setiap penjualan memiliki gudang. Penjualan baru mencatat akun yang memasukkannya. Detail membawa referensi produk, kuantitas, dan harga jual saat transaksi. Nomor dan detail penjualan lama tetap menggunakan ID asal. |
| `stock_movements` | Produk, gudang, arah, kuantitas positif, dan waktu. Satu baris menunjuk tepat satu sumber, yaitu `goods_receipt_item_id` untuk penerimaan, `sale_item_id` untuk penjualan, atau `legacy_receipt_id` untuk barang masuk lama. Ketiga referensi dilindungi foreign key dan batasan unik per sumber. |
| `stock_receipts` | Arsip penerimaan awal yang dipakai untuk menelusuri mutasi hasil migrasi. |

Aktifkan foreign key dan pertahankan referensi dokumen transaksi. Master yang digunakan dokumen dikelola melalui status aktif. Gunakan satu proyeksi saldo dari `stock_movements` untuk ringkasan, validasi checkout, dan laporan. Filter GR memakai tanggal penerimaan. Riwayat penjualan menyaring waktu transaksi menurut hari lokal dengan rentang awal tanggal hingga awal hari setelah tanggal akhir.

## Migrasi dari database lama

1. Skema 3 menambahkan kategori `Umum`, gudang `Gudang Utama`, dan satuan `Pcs` sebagai nilai awal untuk migrasi katalog. Produk lama aktif dan memiliki stok minimum 0. Pertahankan ID, SKU, nama, dan harga produk yang tersimpan.
2. Skema 4 menambahkan tabel `users`. Pada database baru atau hasil upgrade, pengguna membuat Admin pertama melalui aplikasi. Data transaksi dan master dari skema sebelumnya tetap bisa dibuka setelah masuk.
3. Saat fitur penerimaan dan ledger diaktifkan, isi gudang asal pada penjualan lama dengan Gudang Utama. Buat satu mutasi `IN` dari setiap baris penerimaan lama dan satu mutasi `OUT` dari setiap detail penjualan lama. Gunakan waktu dan ID dokumen asal.
4. Ubah pembacaan saldo dan penulisan penjualan ke ledger pada tahap yang sama. Simpan GR sebagai sumber penerimaan baru. Penerimaan dari versi awal tetap tersedia sebagai arsip. Perubahan skema dan pengisian data berjalan berurutan dalam transaksi migrasi.
5. Cocokkan saldo sebelum dan sesudah migrasi. Uji jalur instalasi baru, upgrade dari skema 1 sampai skema aktif, serta buka ulang database hasil upgrade. Pastikan setiap sumber memiliki satu mutasi saat ledger diterapkan.

[Rancangan kebutuhan](prd.md) · [Skenario pengujian](pengujian.md#migrasi-dan-regresi)

## Implementasi tahap Master Data

Skema 3 menyimpan `categories`, `suppliers`, `warehouses`, dan atribut katalog pada `products`. Produk baru memilih kategori aktif. Produk yang sudah terkait kategori nonaktif boleh mempertahankan kategori tersebut saat informasi lain diperbarui.

Produk nonaktif dapat ditelusuri dari katalog, ringkasan stok, dan riwayat. Pemilih barang masuk dan keranjang baru menawarkan produk aktif. Repository memeriksa lagi status produk sebelum mencatat barang masuk atau penjualan agar keranjang yang terbuka sebelumnya ikut divalidasi.

Satuan adalah label satuan dasar produk. Kuantitas lama dibaca sebagaimana tercatat. Ringkasan dan penjualan tahap ini memakai saldo dari penerimaan dan penjualan versi awal. Pada V2-05, ledger menyediakan saldo per gudang bersama alur penerimaan PO. [Roadmap](../roadmap.md#lite-erp-flutter-versi-2)

## Implementasi tahap Login dan Hak Akses

Nama pengguna dinormalisasi sebelum disimpan atau dipakai untuk masuk. Admin menetapkan kata sandi 12–128 karakter untuk akun baru atau saat reset. Kata sandi disimpan sebagai digest versi PBKDF2-HMAC-SHA256 dengan 600.000 iterasi dan salt acak per akun. Perhitungan berjalan di isolate Dart agar antarmuka tetap merespons. [API PBKDF2](https://pub.dev/documentation/cryptography/latest/cryptography/Pbkdf2-class.html) · [Panduan penyimpanan kata sandi OWASP](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)

Sesi berada di memori dan berakhir saat proses aplikasi berhenti atau pengguna keluar. Mengganti kata sandi atau mengubah peran akun yang sedang dipakai juga mengakhiri sesi. Pembuatan Admin pertama dan pengecekan agar selalu ada satu Admin aktif dilakukan dalam transaksi SQLite.

| Peran | Akses pada tahap V2-03 |
| --- | --- |
| Admin | Kelola akun dan master, catat penjualan, lihat stok dan riwayat penjualan. |
| Pengadaan | Lihat produk, pemasok, dan stok. |
| Gudang | Lihat stok dan catat barang masuk. |

Admin juga dapat mencatat barang masuk pada alur versi awal selama penerimaan PO masih dalam pengembangan. Repository memeriksa peran dari akun aktif di SQLite sebelum membaca data terbatas atau menyimpan perubahan. Pemeriksaan dan penulisan berada dalam transaksi yang sama untuk perubahan akun, master, barang masuk, dan penjualan.

## Implementasi tahap Purchase Order

Skema 5 menambahkan tabel pesanan dan detail. Nomor `PO-000001` dibentuk dari ID pesanan yang unik. Tanggal pesanan tersimpan sebagai tanggal kalender lokal. Repository menghitung total rupiah dari detail dan mencatat akun pembuat, akun penyetuju, serta waktu persetujuan.

Pengadaan dapat mengubah dan menyetujui draf. Admin memiliki akses baca seluruh pesanan, sedangkan Gudang dapat membuka pesanan berstatus `APPROVED`. Daftar dapat dicari menurut nomor atau pemasok dan difilter menurut status yang tersedia bagi peran tersebut.

Simpan draf dan setujui PO memeriksa peran, status, serta revisi dokumen dalam transaksi SQLite yang sama dengan penulisan. Persetujuan memvalidasi ulang pemasok dan produk, lalu menyimpan kode, nama, kontak pemasok, SKU, nama barang, dan satuan pada dokumen. Jumlah dan harga beli berasal dari draf yang disimpan. Penerimaan barang pada tahap berikutnya akan memakai detail yang sudah dikunci.

## Implementasi penerimaan dan persediaan

Skema 6 memindahkan penjualan lama ke Gudang Utama dan membuat mutasi dari detail penjualan serta barang masuk lama. ID, waktu, harga penjualan, dan sumber mutasi tetap dapat ditelusuri. Skema baru menjaga gudang sebagai referensi wajib pada header penjualan dan mengisi akun pada penjualan baru.

Gudang menerima PO yang disetujui dengan jumlah fisik yang cocok di seluruh baris. Satu transaksi menyimpan GR, detail, mutasi masuk dan perubahan status ke `COMPLETED`. Batasan unik pada referensi PO menolak penerimaan ganda. Detail GR merujuk identitas barang yang dikunci saat persetujuan PO.

Ringkasan dan checkout membaca `stock_movements` melalui proyeksi saldo yang sama. Kartu mutasi menampilkan transaksi masuk dan keluar untuk produk di satu gudang, termasuk dokumen barang masuk sebelum skema 6. Gudang nonaktif masih dapat diperiksa dari tab Stok. Penjualan dan GR baru memerlukan gudang aktif.

## Implementasi laporan

PDF memakai snapshot pesanan yang sudah disetujui, termasuk identitas pemasok dan produk saat persetujuan. Paket Dart `pdf` membuat dokumen secara lokal dengan font Roboto dari aset aplikasi. Paket `printing` merender pratinjau dan membuka dialog cetak Android yang menyediakan penyimpanan PDF. Admin dan Pengadaan dapat membuka PDF untuk pesanan disetujui atau selesai. [Dokumentasi pdf](https://pub.dev/packages/pdf) · [Dokumentasi printing](https://pub.dev/packages/printing)

Riwayat GR menyaring data berdasarkan tanggal terima dan gudang. Rentang mencakup tanggal awal sampai akhir. Admin dan Gudang dapat membaca identitas PO, pemasok, tujuan gudang, serta baris yang berasal dari snapshot pesanan.
