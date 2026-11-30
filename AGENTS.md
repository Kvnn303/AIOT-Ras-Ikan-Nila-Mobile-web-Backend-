# AGENTS.md: AIoT RAS Nila (Kelompok 5 AI OTY)

Baca berkas ini dulu setiap sesi baru, lalu baca `CLAUDE.md` dan `DESIGN.md` di folder yang sama.
Bahasa balasan ke pengguna: **Bahasa Indonesia**. Nama kode (tabel, variabel, route): Inggris.

## 1. Proyek
Sistem monitoring dan kontrol kualitas air kolam terpal ikan nila (RAS).
Folder induk: `C:\laragon\www\aiot ras`
- `aiot-ras-backend`: Laravel 13, PHP 8.4, MySQL `aiot_ras`, Sanctum (API), session (web).
- `aiot_ras_mobile`: Flutter. Petugas Kolam = tampilan data sensor saja (view-only). Admin Sistem = menu "Kelola" (CRUD kolam, perangkat, ambang, pengguna) lewat /api/v1. Tanpa kontrol aktuator.
- Web admin: bagian dari backend (Blade + Tailwind + Alpine + Chart.js, tanpa CDN).

## 2. Pembaruan yang MENGGANTIKAN CLAUDE.md jika berbeda
- Parameter ada **6**: pH, suhu, amonia, kekeruhan, oksigen terlarut (DO), level air.
- Mobile (REVISI, tugas kuliah): Petugas = hanya tampil data. Admin = tampil data + CRUD lewat menu "Kelola" yang memakai endpoint /api/v1/admin/* dan /api/v1/users yang sudah ada.
  Web admin tetap ada (dasbor + CRUD + Swagger). Backend tidak boleh diubah hanya untuk mobile tanpa persetujuan.
- Login: email+kata sandi dan Google SSO (hanya akun yang sudah terdaftar dan aktif; tanpa pendaftaran otomatis).
- Kontrol aktuator manual **ditunda** (tahap 2B). Jangan dibangun kecuali diminta.
- Tahap 2 (kamera, YOLO, rekomendasi AI) **jangan dikerjakan**.
- Aturan kontrol otomatis (`AutoControlDecider`) **jangan diubah** tanpa persetujuan.

## 3. Aturan kerja (wajib)
1. Satu tugas kecil per langkah. Selesaikan, uji, lapor, berhenti.
2. Sebelum mengedit, tulis daftar berkas yang akan diubah. Baca berkas itu dulu.
3. **Jangan mengarang** nama class, method, kolom, route, angka ambang, atau hasil uji.
   Jika tidak yakin, cari di kode (`grep`/baca berkas). Jika tetap tidak ada, tanya.
4. Pakai ulang service lama (`PondService`, `PondMonitoringService`, `AlertService`,
   `ThresholdEvaluator`, `SensorParameter`). Controller tipis, logika di Service.
5. TDD: tulis test dulu, lalu kode. Jangan menghapus atau melemahkan test lama agar lolos.
6. Migrasi baru untuk perubahan skema. Jangan edit migrasi lama. Jangan `migrate:fresh` tanpa izin.
7. Jangan ubah `DESIGN.md`, `CLAUDE.md`, SRS, atau diagram. Jika ada masalah, laporkan.
8. Jangan menaruh rahasia (`.env`, APP_KEY, kunci perangkat) di kode, log, atau laporan.
9. Warna dan tipografi hanya dari token `DESIGN.md`. Tidak boleh hex baru. Status = warna + ikon + kata.
10. Seluruh teks antarmuka bahasa Indonesia.

## 4. Perintah dan batas waktu
- Jangan menjalankan server di foreground. Beri timeout 120 detik pada perintah panjang.
- Jika perintah gagal 2 kali dengan penyebab sama: berhenti, laporkan galat apa adanya.
- Backend: `php artisan test`, `vendor/bin/pint --test`, `npm run build`.
- Mobile: `flutter analyze`, `flutter test`.
- Jalankan: `php artisan serve` lalu `http://127.0.0.1:8000/login`.
- Demo Flutter web dengan Google SSO: `flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=GOOGLE_WEB_CLIENT_ID=<client-id-web>`.

## 5. Format laporan (wajib, jujur)
1. Berkas dibuat/diubah
2. Service/model lama yang dipakai (nama pasti)
3. Hasil test, pint, build (angka nyata, tempel keluaran ringkas)
4. Yang BELUM dijalankan atau diuji (tulis eksplisit)
5. Penyimpangan dari DESIGN.md/CLAUDE.md dan alasannya
6. Cara menjalankan
7. Satu langkah berikutnya

Jangan menulis "berjalan" atau "lolos" untuk hal yang belum dijalankan.

## 6. Status
- [x] Backend API + 70 test
- [x] Mobile Flutter (analyze bersih, 15 test; belum diverifikasi penuh di Chrome)
- [x] Web 4A: login, layout, dasbor, kolam, riwayat, peringatan (111 test)
- [x] 4A.1 tema web, 4B CRUD admin web, Welcome, logo, API v1 + OpenAPI + Swagger lokal (243 test backend)
- [ ] 7B: mobile memakai /api/v1 + galat seragam
- [ ] 8A/8B: Google SSO (backend+web, lalu mobile)
- [ ] 9A: mobile CRUD Admin (menu Kelola)
- [ ] Kontrol aktuator (2B), firmware ESP32, APK Android, Tahap 2
