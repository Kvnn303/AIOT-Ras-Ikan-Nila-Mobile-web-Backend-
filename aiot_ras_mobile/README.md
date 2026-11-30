# AIoT RAS Mobile (Flutter)

Aplikasi mobile/web untuk **Petugas Kolam** dalam memantau kualitas air kolam terpal ikan nila (*view-only*: daftar kolam, detail parameter, grafik riwayat, peringatan, dan pengaturan notifikasi dalam aplikasi).

## Konfigurasi Basis URL (`API_BASE_URL`)

Gunakan `--dart-define=API_BASE_URL=<host>` menunjuk ke **host backend tanpa `/api`** (nilai default: `http://127.0.0.1:8000`). Klien HTTP menambahkan prefiks `/api/v1` secara otomatis.

> Nilai lama yang masih berakhiran `/api` tetap dinormalisasi oleh aplikasi agar tidak merusak build yang sudah ada.

## Menjalankan di Chrome

```powershell
cd aiot_ras_mobile
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=GOOGLE_WEB_CLIENT_ID=<client-id-web>
```

`GOOGLE_WEB_CLIENT_ID` adalah Client ID web publik dari konfigurasi Google Identity Services, bukan secret. Jika nilainya kosong, tombol Google tidak ditampilkan dan login email/kata sandi tetap tersedia.

Atau jalankan dalam mode data simulasi (tanpa server backend):

```powershell
flutter run -d chrome --dart-define=USE_MOCK=true
```

## Pengujian dan Analisis

```powershell
flutter analyze --no-pub
flutter test --no-pub
```
