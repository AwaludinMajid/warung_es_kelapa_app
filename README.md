# Warung Es Kelapa App

Aplikasi Flutter untuk manajemen warung es kelapa, menyediakan fitur pengelolaan stok, penjualan, analisis data, dan manajemen pengguna dengan integrasi Firebase untuk autentikasi dan penyimpanan data.

## Fitur Utama

- **Dashboard Admin**: Tampilan statistik penjualan, stok, dan pengguna.
- **Manajemen Stok**: Tambah, edit, dan hapus produk/stok es kelapa.
- **Manajemen Penjualan**: Rekam dan lihat data penjualan harian.
- **Manajemen Pengguna**: Kelola akun admin dan karyawan.
- **Analisis Data**: Grafik penjualan dan produk terlaris.
- **Autentikasi**: Login menggunakan Firebase Auth.
- **Penyimpanan Data**: Menggunakan Firestore untuk menyimpan data stok, penjualan, dan pengguna.

## Teknologi yang Digunakan

- **Flutter**: Framework untuk pengembangan aplikasi mobile cross-platform.
- **Firebase**: Untuk autentikasi (Auth), penyimpanan data (Firestore), dan konfigurasi (Firebase Core).
- **Dart**: Bahasa pemrograman utama.
- **fl_chart**: Untuk visualisasi data dalam bentuk grafik.

## Diagram Proyek

Proyek ini menyertakan beberapa diagram untuk memahami alur dan arsitektur:

- [Diagram Alur Penggunaan](diagram_alur_penggunaan.mmd)
- [Diagram Arsitektur Aplikasi](diagram_arsitektur_aplikasi.mmd)
- [Diagram Fitur Aplikasi](diagram_fitur_aplikasi.mmd)
- [Diagram Kerangka Pemikiran](diagram_kerangka_pemikiran.mmd)
- [Diagram Use Case](diagram_use-case.mmd)

## Instalasi dan Menjalankan

### Prasyarat

- Flutter SDK (versi terbaru)
- Dart SDK
- Akun Firebase untuk konfigurasi

### Langkah Instalasi

1. Clone repositori ini:
   ```
   git clone https://github.com/Enryu9954/warung_es_kelapa_app.git
   cd warung_es_kelapa_app
   ```

2. Install dependencies:
   ```
   flutter pub get
   ```

3. Konfigurasi Firebase:
   - Salin file `google-services.json` ke folder `android/app/`.
   - Pastikan konfigurasi Firebase di `firebase_options.dart` sudah benar.

4. Jalankan aplikasi:
   ```
   flutter run
   ```

## Struktur Proyek

```
lib/
├── main.dart          # Entry point aplikasi
├── firebase_options.dart  # Konfigurasi Firebase
├── models/            # Model data
├── pages/             # Halaman UI
├── services/          # Layanan (Firebase, dll.)
└── utils/             # Utilitas
```

## Kontribusi

Kontribusi sangat diterima! Silakan buat issue atau pull request untuk perbaikan atau fitur baru.

## Lisensi

Proyek ini menggunakan lisensi MIT. Lihat file LICENSE untuk detail lebih lanjut.
