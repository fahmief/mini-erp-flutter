# Roadmap dan Alur GitHub

Backlog di bawah sudah tersedia sebagai [delapan issue proyek](https://github.com/fahmief/mini-erp-flutter/issues).

## Milestone

| Tahap | Pekerjaan | Hasil yang bisa ditinjau |
| --- | --- | --- |
| 1. Perencanaan | Cocokkan scope dengan rubrik. Tetapkan alur demo, kriteria penerimaan, sketsa layar, arsitektur, ERD, dan estimasi Function Point. Cek akses Understand 2.6 serta dukungan Dart. | PRD dan desain versi awal, skenario uji, serta issue dengan bukti atau temuan kompatibilitas. |
| 2. Setup | Siapkan Flutter dan target Android, lalu buat repository untuk mencatat progres. Buat kerangka Flutter di branch terpisah setelah rancangan siap. | Commit dokumen, kerangka aplikasi bisa dijalankan, dan petunjuk menjalankan proyek. |
| 3. MVP | Selesaikan produk dan barang masuk, penjualan, lalu ringkasan stok dan riwayat. Uji tiap fitur saat dibuat. | Pull request per fitur dengan kriteria penerimaan dan hasil uji, serta demo alur utama. |
| 4. Evaluasi dan demo | Jalankan uji menyeluruh, finalkan Function Point, dan kumpulkan hasil analisis kode. | Laporan dengan hasil aktual, bukti pengujian, dan versi demo yang terkait dengan commit. |

## Backlog issue

| ID rencana | Judul issue | Selesai ketika |
| --- | --- | --- |
| ERP-01 | Tinjau scope MVP dan rubrik | Alur demo, daftar fitur, target Android, dan ketentuan penilaian dicatat di PRD. |
| ERP-02 | Periksa Understand 2.6 untuk Dart | Versi, akses, dan hasil percobaan tercatat. Jika Dart tidak dapat dianalisis, tindak lanjut dan keputusan dosen dicatat. |
| ERP-03 | Siapkan GitHub dan lingkungan Flutter Android | Dokumen tercatat di GitHub. Versi Flutter serta hasil `flutter doctor -v` dan `flutter devices` tercatat. Kerangka aplikasi berjalan di Android. |
| ERP-04 | Buat master produk | FR-01 berjalan dengan penyimpanan SQLite dan uji duplikasi serta pencarian. |
| ERP-05 | Catat barang masuk | FR-02 berjalan dengan validasi jumlah dan penyimpanan penerimaan. |
| ERP-06 | Simpan penjualan secara atomik | FR-03 berjalan dengan validasi stok, penanganan kegagalan, dan uji penjualan multi-item. |
| ERP-07 | Tampilkan ringkasan stok dan riwayat | FR-04 dan FR-05 memenuhi penerimaan dan uji persistensi. |
| ERP-08 | Finalkan evaluasi dan siapkan demo | Function Point mengikuti scope akhir, laporan analisis dan uji terhubung ke commit, serta alur demo siap. |

ERP-01 dan ERP-02 dapat berjalan bersamaan. ERP-04 dan ERP-05 memberi data awal untuk menguji ERP-06. ERP-07 dapat dimulai ketika kontrak data stabil. ERP-08 memakai versi MVP yang sama untuk laporan dan demo.

## Setup lingkungan dan commit pertama

1. Pastikan Flutter SDK tersedia di `PATH`, jalankan `flutter --version`, `flutter doctor -v`, dan `flutter devices`. Siapkan satu Android Emulator atau perangkat yang terdeteksi. [Setup Android untuk Flutter](https://docs.flutter.dev/platform-integration/android/setup)
2. Gunakan repo `mini-erp-flutter` atau repo kelompok yang sudah ditentukan. Visibilitas awal yang disarankan adalah private jika sesuai aturan pengumpulan. Commit dokumen awal memakai pesan `docs: draft mini ERP project plan`, lalu push ke branch `main` pada repo baru. Jika repo kelompok sudah ada, masukkan dokumen melalui branch dan pull request. [Menerbitkan repo lokal ke GitHub](https://docs.github.com/en/migrations/importing-source-code/using-the-command-line-to-import-source-code/adding-locally-hosted-code-to-github)
3. Buat issue dari backlog. Isi tujuan, ID fitur, kriteria selesai, dan assignee bila dikerjakan berkelompok. Catat tanggal milestone setelah jadwal pengumpulan diketahui.

Untuk repo pribadi baru, jalankan perintah berikut dari folder proyek setelah login ke akun yang sesuai di GitHub CLI. [Referensi GitHub CLI](https://cli.github.com/manual/gh_repo_create)

```powershell
git init -b main
git add README.md AGENTS.md docs
git commit -m 'docs: draft mini ERP project plan'
gh repo create mini-erp-flutter --private --source . --remote origin --push
```

## Mencatat progres

- Gunakan kolom **Backlog → In Progress → Review → Done** di GitHub Projects jika memakai board. Isi status dari pekerjaan dan bukti yang sudah ada. [GitHub Projects](https://docs.github.com/en/issues/planning-and-tracking-with-projects/learning-about-projects/about-projects)
- Untuk satu pekerjaan, buat branch seperti `feat/stock-receipts`, lalu commit perubahan kecil seperti `feat: record incoming stock`. Buka pull request ke `main` yang memuat ringkasan, cara mencoba, hasil tes, dan tangkapan layar jika UI berubah. Tulis `Closes #5` bila issue GitHub yang relevan bernomor 5. [Menautkan PR ke issue](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue)
- Pindahkan issue ke **Done** setelah kriteria selesai diverifikasi dan perubahan digabung. Untuk update milestone, tulis pekerjaan yang selesai beserta tautan PR, pekerjaan berikutnya, dan hambatan yang perlu ditangani.
