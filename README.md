# Warung Es Kelapa App

Aplikasi **Point of Sale (POS)** berbasis Flutter yang digunakan untuk membantu pencatatan penjualan, pengelolaan stok, analisis data, dan manajemen pengguna pada Warung Es Kelapa.

Project ini dibuat sebagai latihan pengembangan aplikasi mobile serta sebagai portofolio untuk menunjukkan kemampuan dalam membangun aplikasi menggunakan Flutter dan Firebase.

---

## Fitur Utama

- Dashboard Admin (statistik penjualan, stok, dan pengguna)
- Manajemen Stok (tambah, edit, hapus produk)
- Manajemen Penjualan (pencatatan transaksi harian)
- Manajemen Pengguna (admin dan karyawan)
- Analisis Data (grafik penjualan dan produk terlaris)
- Autentikasi pengguna menggunakan Firebase Authentication
- Penyimpanan data menggunakan Cloud Firestore

---

## Teknologi yang Digunakan

- Flutter
- Dart
- Firebase Authentication
- Cloud Firestore
- Firebase Core
- fl_chart (visualisasi grafik)
- Git
- GitHub

---

## Diagram Proyek

Proyek ini menyertakan beberapa diagram untuk memahami alur dan arsitektur sistem:

- Diagram Alur Penggunaan
- Diagram Arsitektur Aplikasi
- Diagram Fitur Aplikasi
- Diagram Kerangka Pemikiran
- Diagram Use Case

---

## Instalasi dan Menjalankan Project

### Prasyarat

Pastikan sudah menginstall:

- Flutter SDK
- Dart SDK
- Android Studio / VS Code
- Akun Firebase

---

### 1. Clone Repository

```bash
git clone https://github.com/Enryu9954/warung_es_kelapa_app.git
cd warung_es_kelapa_app
```

---

### 2. Install Dependencies

```bash
flutter pub get
```

---

### 3. Konfigurasi Firebase

Pastikan konfigurasi Firebase sudah benar.

File konfigurasi:

```
lib/firebase_options.dart
```

Untuk Android, tambahkan file:

```
android/app/google-services.json
```

---

### 4. Jalankan Aplikasi

```bash
flutter run
```

---

## Struktur Project

```
lib/
├── main.dart
├── firebase_options.dart
├── models/        # Model data aplikasi
├── pages/         # Halaman UI aplikasi
├── services/      # Service Firebase dan logika aplikasi
└── utils/         # Helper dan utilitas tambahan
```

---

## Screenshot Aplikasi

Tambahkan screenshot aplikasi agar lebih mudah dipahami.

Contoh:

```
screenshots/login.png
screenshots/dashboard.png
screenshots/transaksi.png
```

Lalu tampilkan di README seperti ini:

![Login](screenshots/login.png)

![Dashboard](screenshots/dashboard.png)

![Transaksi](screenshots/transaksi.png)

---

## Tujuan Project

Project ini dibuat untuk:

- Membantu digitalisasi pencatatan penjualan pada warung kecil
- Melatih kemampuan pengembangan aplikasi mobile menggunakan Flutter
- Menjadi portofolio pengembangan aplikasi mobile

---

## Developer

M. Awaludin Majid  
Teknik Informatika  
Universitas Pancasakti Bekasi

GitHub:  
https://github.com/Enryu9954

---

