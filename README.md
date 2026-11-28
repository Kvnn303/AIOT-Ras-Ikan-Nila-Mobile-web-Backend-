# AIoT RAS Monitoring Kolam Ikan Nila

Sistem monitoring kualitas air kolam terpal ikan nila berbasis *Recirculating Aquaculture System* (RAS) — Kelompok 5 AI OTY.

Memantau 6 parameter kualitas air secara berkala: **pH**, **suhu**, **amonia**, **kekeruhan**, **oksigen terlarut (DO)**, dan **level air**, serta mengelola peringatan ambang batas.

## Struktur Folder

- `aiot-ras-backend/` — Backend API (Laravel 13, PHP 8.4, MySQL, Sanctum) dan antarmuka Web Admin (Blade, Tailwind CSS, Alpine.js, Chart.js).
- `aiot_ras_mobile/` — Aplikasi mobile Flutter untuk Petugas Kolam (tampilan data sensor, riwayat grafik, peringatan, dan pengaturan notifikasi dalam aplikasi).
- `assets/` — Aset visual proyek (termasuk `logo.png`).
- `AGENTS.md` — Aturan kerja dan ringkasan status proyek.
- `DESIGN.md` — Spesifikasi desain dan token warna/tipografi.

## Catatan Lingkungan (`.env`)

Berkas `.env` **tidak disertakan** di repositori ini demi keamanan. Sebelum menjalankan backend, salin berkas contoh dan buat kunci aplikasi baru:

```powershell
cd aiot-ras-backend
copy .env.example .env
php artisan key:generate
```

Sesuaikan konfigurasi basis data (`DB_*`) pada `.env` sesuai lingkungan lokal Anda (mis. MySQL `aiot_ras` di Laragon).

## Cara Menjalankan

### 1. Backend & Web Admin (`aiot-ras-backend`)

```powershell
cd aiot-ras-backend
composer install
npm install
npm run build
php artisan migrate --seed
php artisan test
php artisan serve
```

Akses web melalui `http://127.0.0.1:8000/login`.

### 2. Aplikasi Mobile (`aiot_ras_mobile`)

```powershell
cd aiot_ras_mobile
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

(`API_BASE_URL` menunjuk ke host tanpa `/api`; klien mobile menambahkan `/api/v1` otomatis.)

## Akun Demo (Hanya untuk Pengembangan Lokal)

Seeder bawaan (`DatabaseSeeder.php`) menyediakan akun contoh berikut **khusus untuk pengujian/pengembangan lokal** (jangan digunakan di produksi):

| Peran | Email | Kata Sandi (Dev) |
| --- | --- | --- |
| Admin (Web) | `admin@ras.local` | `password` |
| Petugas Kolam (Mobile/Web) | `petugas@ras.local` | `password` |
