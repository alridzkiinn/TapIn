# TapIn — Sistem Informasi Presensi & Pengelolaan Karyawan

Sistem informasi presensi dan pengelolaan karyawan lintas platform (**Android, iOS, dan Web Desktop Admin**) berbasis arsitektur *Self-Hosted Server* untuk **PT Victory International Futures Cabang Malang**. Aplikasi ini mengintegrasikan verifikasi biometrik wajah (*Face Recognition* 128-dimensi) dan geolokasi GPS secara *real-time* sesuai kebijakan operasional perusahaan.

---

## Fitur Utama

### Portal Karyawan (`FP`, `Asman`, `MM`, `CMM`, `BDM`)
* **Pendaftaran Biometrik Wajah Mandiri:** Perekaman sampel vektor wajah 128-dimensi satu kali (terkunci otomatis setelah tersimpan).
* **Presensi Masuk & Pulang (*Face Scan* + GPS):** Validasi kecocokan wajah dan koordinat lokasi secara *real-time* (radius maksimal ≤ 150 meter dari titik kantor untuk jabatan `FP` dan `Asman`, serta fleksibilitas lokasi untuk `MM`, `CMM`, dan `BDM`).
* **Deteksi Kondisi Waktu Otomatis:** Pencatatan keterlambatan, pulang awal (< jam pulang SOP) disertai alasan untuk verifikasi Admin, serta lembur otomatis (≥ 1 jam setelah jam pulang SOP).
* **Pengajuan Izin & Sakit (Hari H & Susulan H+2):** Pengajuan izin/sakit pada hari berjalan maupun pengajuan susulan maksimal 2 hari kerja (H+2) untuk mengganti status `Alpha` beserta unggahan bukti surat.
* **Riwayat & Manajemen Profil:** Filter riwayat kehadiran bulanan/tahunan, pembaruan biodata, dan penggantian kata sandi mandiri.

### Dashboard Admin HRD (Web Desktop & Mobile)
* **Monitoring Kehadiran *Real-Time*:** Pantauan status kehadiran harian secara langsung (Hadir, Belum Presensi, Terlambat, Pulang Awal, Izin/Sakit, dan Lembur) dilengkapi *badge* dan *banner* antrean *approval*.
* **Kelola Akun Karyawan:** Manajemen data karyawan (CRUD), pencarian dan filter lanjutan, serta fitur *Reset Biometrik Wajah*.
* **Master Jadwal & Peta Lokasi Kantor:** Pengaturan jam masuk dan jam pulang SOP (Senin–Jumat) serta penentuan titik koordinat pusat kantor melalui peta interaktif OpenStreetMap.
* **Approval Perizinan:** Verifikasi (Setujui/Tolak/Ubah Keputusan) untuk pengajuan izin, sakit, keterlambatan, dan pulang awal lengkap dengan pratinjau bukti surat layar penuh.
* **Rekapitulasi & Ekspor Laporan:** Ringkasan tingkat kehadiran bulanan serta ekspor laporan ke format **PDF** dan **Excel (`.xlsx`)**.

---

## Teknologi yang Digunakan (*Tech Stack*)
* **Frontend:** Flutter SDK (Dart) dengan struktur kode modular (`utils/`, `widgets/`, `services/`, `screens/admin/`, `screens/karyawan/`).
* **Backend REST API:** Node.js & Express.js (arsitektur MVC, autentikasi JWT, enkripsi password Bcrypt, serta *middleware* unggahan Multer).
* **Biometrik Wajah (*Computer Vision*):** Python 3 & OpenCV (`YuNet` Face Detection & `SFace` 128-D Face Recognition).
* **Database:** MySQL / MariaDB (6 tabel relasional: `admin`, `karyawan`, `jadwal`, `presensi`, `pengajuan_izin`, `approval`).

---

## Struktur Direktori

```text
flutterProject/
├── backend_presensi_viffx/      # REST API Node.js, Engine Wajah Python, & Skema SQL
│   ├── config/                  # Konfigurasi koneksi database MySQL
│   ├── controllers/             # Logika bisnis (Auth, Admin, Presensi, Izin, Laporan)
│   ├── database/                # Berkas SQL bersih (presensi_viffx.sql)
│   ├── middlewares/             # Validasi token & unggahan berkas (Multer)
│   ├── models/                  # Kueri SQL relasional
│   ├── models_ai/               # Model ONNX YuNet & SFace
│   ├── routes/                  # Definisi endpoint REST API
│   ├── uploads/                 # Penyimpanan foto wajah, scan presensi, & surat izin
│   ├── .env.example             # Templat konfigurasi environment
│   └── index.js                 # Entry point server Express.js
└── mobile_presensi_viffx/       # Aplikasi Klien Multi-Platform Flutter
    └── lib/
        ├── screens/             # Halaman Login, Dashboard Admin (5 tab), & Karyawan (3 tab + dialog)
        ├── services/            # Layanan komunikasi HTTP REST API (api_service.dart)
        ├── theme/               # Konfigurasi tema & palet warna
        ├── utils/               # Input formatter (+628 & jam)
        └── widgets/             # Komponen UI bersama (FaceScannerDialog, BuktiSuratViewer, Toast)
```

---

## Panduan Instalasi & Menjalankan Sistem

### 1. Persiapan Basis Data (MySQL / XAMPP)
1. Jalankan layanan **Apache** dan **MySQL** melalui XAMPP Control Panel.
2. Buka **phpMyAdmin** (`http://localhost/phpmyadmin`), lalu buat database baru bernama `presensi_viffx`.
3. Impor berkas skema database dari `backend_presensi_viffx/database/presensi_viffx.sql`.

### 2. Menjalankan Server Backend (Node.js & Python)
1. Masuk ke direktori `backend_presensi_viffx`:
   ```bash
   cd backend_presensi_viffx
   ```
2. Salin berkas `.env.example` menjadi `.env`, lalu sesuaikan konfigurasi database dan `JWT_SECRET`.
3. Instal seluruh dependensi Node.js dan pustaka Python OpenCV:
   ```bash
   npm install
   pip install opencv-python numpy
   ```
4. Jalankan server backend:
   ```bash
   node index.js
   ```

### 3. Menjalankan Aplikasi Klien (Flutter)
1. Buka direktori `mobile_presensi_viffx` dan sesuaikan alamat `customServerUrl` / `defaultIp` pada `lib/services/api_service.dart` agar mengarah ke alamat IP server backend.
2. Unduh paket Flutter dan jalankan aplikasi:
   ```bash
   cd mobile_presensi_viffx
   flutter pub get
   flutter run
   ```