# Warung Es Kelapa App

Aplikasi Flutter untuk mengelola warung es kelapa, menyediakan fitur pemesanan, manajemen produk, dan integrasi dengan Firebase untuk penyimpanan data dan autentikasi.

## Fitur Utama

- **Pemesanan Online**: Pengguna dapat memesan es kelapa secara online.
- **Manajemen Produk**: Admin dapat menambah, mengedit, dan menghapus produk.
- **Autentikasi**: Login dan registrasi menggunakan Firebase Auth.
- **Penyimpanan Data**: Menggunakan Firestore untuk menyimpan data produk dan pesanan.
- **UI Responsif**: Desain antarmuka yang ramah pengguna untuk mobile.

## Teknologi yang Digunakan

- **Flutter**: Framework untuk pengembangan aplikasi mobile cross-platform.
- **Firebase**: Untuk autentikasi (Auth), penyimpanan data (Firestore), dan konfigurasi (Firebase Core).
- **Dart**: Bahasa pemrograman utama.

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
