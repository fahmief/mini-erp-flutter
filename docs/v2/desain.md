# Desain Mini ERP Toko v0.2.0

Dokumentasi ini mengikuti aplikasi pada tag `v0.2.0` dan SQLite skema 6. Admin, Pengadaan, dan Gudang memakai satu perangkat secara bergantian. PO berarti Purchase Order, sedangkan GR berarti Goods Receipt. [PDF desain](Desain-Mini-ERP-Toko-v0.2.0.pdf) · [Desain MVP](../desain.md) · [PRD](prd.md) · [Evaluasi dan alur demo](evaluasi.md) · [Versi aplikasi](https://github.com/fahmief/mini-erp-flutter/tree/v0.2.0)

## Aktor dan akses

```mermaid
flowchart TB
    A["Admin"] --> AM(["Kelola akun dan master<br/>Catat dan lihat penjualan<br/>Lihat PO, PDF, dan riwayat GR"])
    P["Pengadaan"] --> PM(["Lihat produk dan pemasok<br/>Buat, ubah, dan setujui PO<br/>Buka PDF PO"])
    G["Gudang"] --> GM(["Buka PO yang disetujui<br/>Catat GR dari PO<br/>Lihat riwayat GR"])
    AM --> ST(["Ketiga peran melihat stok dan kartu mutasi per gudang"])
    PM --> ST
    GM --> ST
```

Pada basis data kosong, pengguna membuat akun Admin pertama. Setelah masuk, aplikasi menampilkan aksi sesuai peran, dan repository memeriksa ulang akun aktif untuk operasi yang dibatasi. Peran diganti dengan keluar lalu masuk memakai akun lain. [Aturan kebutuhan FR-07](prd.md#kebutuhan-fungsional) · [Bukti UJI-13](pengujian.md#hasil-v2-03-login-dan-hak-akses)

## Arsitektur

Flutter dan Material menangani antarmuka Android. Dart menjalankan aturan bisnis. SQLite melalui `sqflite` menyimpan akun lokal, master, dokumen transaksi, dan mutasi. Pembuatan PDF memakai data PO yang sudah disetujui.

```mermaid
flowchart LR
    V["View Flutter<br/>Form dan layar"]
    VM["ViewModel Dart<br/>State dan aksi layar"]
    R["Repository SQLite<br/>Validasi dan transaksi"]
    DB[("SQLite lokal<br/>Skema 6")]
    PDF["PDF dan printing<br/>Pratinjau pada Android"]
    V --> VM --> R --> DB
    V -->|"PO yang sudah dikunci"| PDF
```

| Lapisan | Tanggung jawab |
| --- | --- |
| View | Menampilkan daftar, status, form, dan pesan validasi. Menu ditampilkan sesuai peran sesi. |
| ViewModel | Memuat state layar dan meneruskan aksi pengguna. Kontrak repository masuk melalui konstruktor agar unit test dapat mengganti penyimpanan. |
| Model dan layanan | Menyatakan nilai bisnis seperti `PurchaseStatus` dan `UserRole`. Aplikasi memeriksa peran, aturan transisi, dan kelengkapan input sebelum menyimpan transaksi. |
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

## Flowchart Purchase Order dan penerimaan

### Membuat dan menyetujui PO

```mermaid
flowchart LR
    A(["Pengadaan"]) --> B["Isi pemasok, tanggal,<br/>dan baris barang"]
    B --> C{"Draf valid?"}
    C -->|"Tidak"| E["Tampilkan alasan"]
    E --> B
    C -->|"Ya"| D["Simpan DRAFT<br/>Pilih Setujui PO"]
    D --> I{"Draf terbaru dan<br/>master aktif?"}
    I -->|"Tidak"| K(["Tolak dan buka ulang PO"])
    I -->|"Ya"| J(["Kunci isi PO<br/>Simpan APPROVED"])
```

Draf memerlukan satu pemasok aktif, minimal satu produk aktif, kuantitas dan harga beli positif, serta satu baris per produk. Setelah PO disetujui, Pengadaan atau Admin dapat membuka PDF dengan data yang dibekukan saat persetujuan. [FR-08 dan FR-11](prd.md#kebutuhan-fungsional) · [UJI-14 dan UJI-15](pengujian.md#hasil-v2-04-purchase-order)

### Menerima barang dari PO

```mermaid
flowchart LR
    A(["Gudang"]) --> B["Pilih PO, gudang, tanggal.<br/>Isi jumlah fisik"]
    B --> C{"PO, gudang,<br/>dan jumlah valid?"}
    C -->|"Tidak"| D(["Tolak penerimaan"])
    C -->|"Ya"| E["Tulis GR, detail, dan mutasi IN<br/>Ubah PO ke COMPLETED"]
    E --> F{"Penulisan berhasil?"}
    F -->|"Tidak"| G(["Rollback penerimaan"])
    F -->|"Ya"| H(["Commit dan tampilkan GR"])
```

Di dalam transaksi SQLite, repository memastikan status PO masih `APPROVED`, gudang aktif, dan jumlah fisik setiap baris sama dengan jumlah pada PO. Satu PO mendapat paling banyak satu GR. [FR-02 dan FR-09](prd.md#kebutuhan-fungsional) · [UJI-16 sampai UJI-18](pengujian.md#hasil-v2-05-penerimaan-po-dan-stok-per-gudang)

## Flowchart penjualan dan mutasi

```mermaid
flowchart LR
    A(["Admin"]) --> B["Pilih gudang<br/>dan isi keranjang"]
    B --> D{"Produk dan gudang aktif,<br/>jumlah valid, saldo cukup?"}
    D -->|"Tidak"| E["Tampilkan alasan"]
    E --> B
    D -->|"Ya"| F["Tulis penjualan, detail,<br/>dan mutasi OUT"]
    F --> G{"Penulisan berhasil?"}
    G -->|"Tidak"| H(["Rollback penjualan"])
    G -->|"Ya"| I(["Commit dan tampilkan<br/>nomor penjualan"])
```

Repository membaca ulang gudang, produk, harga saat itu, dan saldo dalam transaksi penyimpanan. Penjualan, ringkasan stok, dan kartu mutasi memakai sumber data yang sama. Saldo tiap produk di satu gudang adalah jumlah `IN` dikurangi jumlah `OUT` dari `stock_movements`. Contoh demo dimulai dengan 10 kopi diterima di Gudang Utama dan 3 kopi terjual dari gudang itu. Saldo 7 ditandai karena berada di bawah minimum 8. [FR-03 sampai FR-05 dan FR-10](prd.md#kebutuhan-fungsional) · [UJI-19 dan UJI-25](pengujian.md#hasil-v2-05-penerimaan-po-dan-stok-per-gudang)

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

## ERD aktual SQLite skema 6

ERD mencakup 13 tabel dan 21 relasi foreign key dalam dua bagian. Atribut utama ditampilkan agar jalur foreign key terbaca. PK berarti primary key, FK berarti foreign key, dan UK berarti nilai unik. Garis menuju detail mengikuti jumlah baris pada dokumen yang berhasil disimpan.

### Master dan pengadaan

```mermaid
erDiagram
    direction LR
    categories |o..o{ products : category_id
    suppliers ||..o{ purchase_orders : supplier_id
    users ||..o{ purchase_orders : created_by
    users |o..o{ purchase_orders : approved_by
    purchase_orders ||..|{ purchase_order_items : purchase_order_id
    products ||..o{ purchase_order_items : product_id
    purchase_orders ||..o| goods_receipts : purchase_order_id
    users ||..o{ goods_receipts : received_by
    warehouses ||..o{ goods_receipts : warehouse_id
    goods_receipts ||..|{ goods_receipt_items : goods_receipt_id
    purchase_order_items ||..o| goods_receipt_items : purchase_order_item_id

    categories {
        INTEGER id PK
        TEXT normalized_name UK
    }
    products {
        INTEGER id PK
        TEXT sku UK
        INTEGER category_id FK
        INTEGER selling_price
    }
    suppliers {
        INTEGER id PK
        TEXT code UK
        TEXT name
    }
    users {
        INTEGER id PK
        TEXT username UK
        TEXT role
    }
    warehouses {
        INTEGER id PK
        TEXT code UK
    }
    purchase_orders {
        INTEGER id PK
        INTEGER supplier_id FK
        INTEGER created_by FK
        INTEGER approved_by FK
        TEXT status
    }
    purchase_order_items {
        INTEGER id PK
        INTEGER purchase_order_id FK
        INTEGER product_id FK
        INTEGER quantity
        INTEGER unit_price
    }
    goods_receipts {
        INTEGER id PK
        INTEGER purchase_order_id FK, UK
        INTEGER warehouse_id FK
        INTEGER received_by FK
        INTEGER received_at
    }
    goods_receipt_items {
        INTEGER id PK
        INTEGER goods_receipt_id FK
        INTEGER purchase_order_item_id FK, UK
        INTEGER quantity
    }
```

`approved_by` dapat kosong pada draf. Setiap GR mengacu pada satu PO melalui foreign key unik. Detail GR menunjuk baris dari PO yang sama. Aplikasi menyimpan snapshot pemasok dan barang pada tabel PO agar dokumen lama tetap memakai data saat persetujuan.

### Persediaan dan penjualan

```mermaid
erDiagram
    direction LR
    warehouses ||..o{ sales : warehouse_id
    users |o..o{ sales : sold_by
    sales ||..|{ sale_items : sale_id
    products ||..o{ sale_items : product_id
    products ||..o{ stock_receipts : product_id
    products ||..o{ stock_movements : product_id
    warehouses ||..o{ stock_movements : warehouse_id
    goods_receipt_items |o..o| stock_movements : goods_receipt_item_id
    sale_items |o..o| stock_movements : sale_item_id
    stock_receipts |o..o| stock_movements : legacy_receipt_id

    warehouses {
        INTEGER id PK
    }
    users {
        INTEGER id PK
    }
    products {
        INTEGER id PK
        INTEGER minimum_stock
    }
    goods_receipt_items {
        INTEGER id PK
    }
    sales {
        INTEGER id PK
        INTEGER warehouse_id FK
        INTEGER sold_by FK
        INTEGER sold_at
    }
    sale_items {
        INTEGER id PK
        INTEGER sale_id FK
        INTEGER product_id FK
        INTEGER quantity
        INTEGER unit_price
    }
    stock_receipts {
        INTEGER id PK
        INTEGER product_id FK
        INTEGER quantity
        INTEGER received_at
    }
    stock_movements {
        INTEGER id PK
        INTEGER product_id FK
        INTEGER warehouse_id FK
        TEXT direction
        INTEGER quantity
        INTEGER occurred_at
        INTEGER goods_receipt_item_id FK, UK
        INTEGER sale_item_id FK, UK
        INTEGER legacy_receipt_id FK, UK
    }
```

Tabel `users`, `products`, `warehouses`, dan `goods_receipt_items` merujuk entitas yang sama dengan bagian pengadaan. Setiap mutasi memiliki tepat satu asal. Mutasi `IN` menunjuk detail GR atau arsip barang masuk lama, sedangkan mutasi `OUT` menunjuk detail penjualan. Setiap asal hanya dapat dipakai satu kali. Aplikasi membuat satu mutasi per detail melalui transaksi yang sama dengan dokumennya.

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

## Class diagram pengadaan

```mermaid
classDiagram
    direction LR
    ChangeNotifier <|-- PurchaseOrdersViewModel
    PurchaseOrdersViewModel ..> PurchaseOrderRepository : pesan dan setujui
    PurchaseOrdersViewModel ..> GoodsReceiptRepository : terima PO
    PurchaseOrderRepository <|.. SqlitePurchaseOrderRepository
    GoodsReceiptRepository <|.. SqliteGoodsReceiptRepository
    PurchaseOrderRepository ..> PurchaseOrder : hasil listOrders()
    PurchaseOrder "1" *-- "1..*" PurchaseLine : lines

    class PurchaseOrdersViewModel {
        +loadOrders()
        +saveDraft()
        +approve()
        +receive()
    }
    class PurchaseOrderRepository {
        <<interface>>
        +listOrders()
        +saveDraft()
        +approve()
    }
    class GoodsReceiptRepository {
        <<interface>>
        +listReceipts()
        +receive()
    }
    class PurchaseOrder {
        +int id
        +PurchaseStatus status
        +String number
        +BigInt total
    }
    class PurchaseLine {
        +int id
        +PurchaseProduct product
        +PurchaseItemInput input
    }
```

Diagram memperlihatkan pewarisan `ChangeNotifier`, implementasi antarmuka repository, dan komposisi dokumen PO dengan baris barangnya. ViewModel menerima repository dari konstruktor, sehingga pengujian dapat memasukkan implementasi pengganti. [ViewModel](../../lib/src/purchase_orders_view_model.dart) · [Model PO](../../lib/src/purchase_order.dart) · [Repository penerimaan](../../lib/src/goods_receipt_database.dart)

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
