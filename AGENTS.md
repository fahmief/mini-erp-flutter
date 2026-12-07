# Panduan Agen Mini ERP

- Gunakan [PRD](docs/prd.md) untuk scope dan aturan bisnis, [desain](docs/desain.md) untuk tanggung jawab tiap lapisan, dan [rencana pengujian](docs/pengujian.md) untuk skenario serta bukti yang dibutuhkan.
- Pertahankan satu sumber perhitungan stok dan batas transaksi SQLite saat menyimpan penjualan. Gunakan repository melalui konstruktor ViewModel agar unit test dapat mengganti penyimpanan.
- Hubungkan perubahan fitur dengan ID kebutuhan dan skenario uji yang terdampak. Saat kebutuhan berubah, perbarui dokumen yang terkait.
- Jalankan `flutter analyze`, `flutter test`, dan skenario Android yang relevan setelah perubahan pada aplikasi. Laporkan hasil aktual dan pemeriksaan yang masih perlu dijalankan.
- Gunakan data fiktif untuk pengujian dan demo. Tulis dokumentasi proyek dalam bahasa Indonesia.
