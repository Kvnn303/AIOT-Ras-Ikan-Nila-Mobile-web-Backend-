# Panduan API AIoT RAS

Spesifikasi lengkap endpoint v1 ada di [`openapi.yaml`](openapi.yaml). Respons sukses API v1 mempertahankan struktur yang digunakan endpoint lama. Timestamp dikirim sebagai ISO 8601; health mengembalikan waktu UTC berakhiran `Z`. Jangan memasukkan token atau kunci perangkat ke source control atau log.

## URL dasar

| Lingkungan | URL dasar |
|---|---|
| Lokal | `http://127.0.0.1:8000` |
| Staging | `https://<host-staging>` (ganti dengan host deployment) |
| Produksi | `https://<host-produksi>` (ganti dengan host deployment) |

Endpoint health memerlukan header `Authorization: Bearer <token>` dengan peran apa pun: `GET /api/v1/health`.

## Autentikasi pengguna dengan Sanctum

1. Kirim `POST /api/v1/login` dengan email dan kata sandi akun pengguna.
2. Ambil `token` dari respons, simpan di penyimpanan rahasia klien, lalu kirim header `Authorization: Bearer <token>` pada rute terlindungi.
3. `POST /api/v1/logout` mencabut token yang sedang digunakan. `GET /api/v1/me` mengembalikan profil akun.
4. Masa berlaku token ditentukan oleh `SANCTUM_EXPIRATION` dalam menit (bawaan 720 menit = 12 jam). Tetapkan nilainya di environment deployment.

### Google SSO

Web menyediakan tombol **Masuk dengan Google** melalui `GET /auth/google` dan callback `GET /auth/google/callback`. Alur memakai state sesi Socialite. API mobile mengirim ID token Google ke `POST /api/v1/auth/google`; respons sukses berisi `token` Sanctum dan `user`, sama seperti login biasa. Hanya akun yang sudah terdaftar dan aktif dengan email Google terverifikasi yang dapat masuk; akun baru tidak dibuat otomatis. Penolakan memakai pesan umum yang sama.

```powershell
$idToken = Read-Host 'ID token Google dari aplikasi'
$body = @{ id_token = $idToken } | ConvertTo-Json -Compress
curl.exe --silent --show-error -X POST `
  -H 'Accept: application/json' -H 'Content-Type: application/json' `
  --data-raw $body http://127.0.0.1:8000/api/v1/auth/google
$idToken = $null
```

Audience yang diterima diatur melalui `GOOGLE_ALLOWED_AUDIENCES` (daftar client ID dipisahkan koma). `AUTH_PASSWORD_LOGIN_ENABLED=false` menonaktifkan login email dan kata sandi tanpa menonaktifkan Google SSO. Login Google berbagi batas lima percobaan per menit dengan endpoint login.

Contoh PowerShell Windows; nilai kredensial dibaca saat dijalankan, tidak disimpan di berkas:

```powershell
$email = Read-Host 'Email'
$securePassword = Read-Host 'Kata sandi' -AsSecureString
$password = [System.Net.NetworkCredential]::new('', $securePassword).Password
$body = @{ email = $email; password = $password } | ConvertTo-Json -Compress
$login = curl.exe --silent --show-error -X POST `
  -H 'Accept: application/json' -H 'Content-Type: application/json' `
  --data-raw $body http://127.0.0.1:8000/api/v1/login | ConvertFrom-Json
$token = $login.token
$ponds = curl.exe --silent --show-error `
  -H 'Accept: application/json' -H "Authorization: Bearer $token" `
  http://127.0.0.1:8000/api/v1/ponds
$password = $null
$securePassword.Dispose()
```

`GET /api/v1/ponds/{pond}/readings/series` menerima `parameter`, opsional `from` dan `to` berformat ISO 8601, serta `bucket=hour|day`.

```powershell
curl.exe --get --silent --show-error `
  -H "Authorization: Bearer $token" -H 'Accept: application/json' `
  --data-urlencode 'parameter=ph' `
  --data-urlencode 'from=<waktu-UTC-awal-ISO8601>' `
  --data-urlencode 'bucket=hour' `
  'http://127.0.0.1:8000/api/v1/ponds/<pond-id>/readings/series'
```

## Autentikasi perangkat

Admin membuat perangkat lewat API admin. Kunci perangkat yang diberikan saat pembuatan/rotasi harus disimpan aman. Ingest menggunakan `POST /api/v1/device/readings` dan header `X-Device-Key`; jangan masukkan nilai kunci ke dokumentasi atau log.

```powershell
$env:AIOT_DEVICE_KEY = Read-Host 'Kunci perangkat'
$reading = @{ ph = 7.2; temperature = 28.0; ammonia = 0.02; turbidity = 15.0; dissolved_oxygen = 6.5; water_level = 85.0 } | ConvertTo-Json -Compress
curl.exe --silent --show-error -X POST `
  -H 'Accept: application/json' -H 'Content-Type: application/json' `
  -H "X-Device-Key: $env:AIOT_DEVICE_KEY" --data-raw $reading `
  http://127.0.0.1:8000/api/v1/device/readings
Remove-Item Env:AIOT_DEVICE_KEY
```

Parameter sensor opsional pada payload ingest: `ph`, `temperature`, `ammonia`, `turbidity`, `dissolved_oxygen`, `water_level`, dan `recorded_at`. Kirim minimal satu nilai sensor. Contoh nilai di atas hanya data ilustrasi, bukan batas aman.

## Paginasi dan filter

Rute daftar yang dipaginasi menerima `page` dan `per_page` (rentang yang diterima 1–100). Resource paginasi memakai `data`, `meta`, dan `links`. Filter disampaikan sebagai query string, misalnya `active`, `pond_id`, `role`, `search`, `parameter`, `from`, dan `to`, sesuai operasi dalam OpenAPI.

## Format galat

```json
{
  "message": "Data yang dikirim tidak valid.",
  "errors": { "parameter": ["Nilai tidak valid."] },
  "code": "validation_error"
}
```

`errors` hanya ada pada galat validasi. Kode: `validation_error`, `unauthenticated`, `forbidden`, `not_found`, `throttled`, dan `server_error`. Produksi tidak mengirim jejak tumpukan.

## Batas laju

- Login: `AIOT_LOGIN_RATE_LIMIT` per menit untuk kombinasi IP dan email.
- API pengguna: `AIOT_API_RATE_LIMIT` per menit per pengguna.
- Ingest: `AIOT_DEVICE_RATE_LIMIT` per menit per perangkat.

Nilai saat ini diset melalui environment/config backend; respons batas laju memakai HTTP 429 dan kode `throttled`.

## Flutter (Dio)

Set `BaseOptions.baseUrl` ke host deployment ditambah `/api/v1`. Kirim `Accept: application/json`. Tambahkan `Authorization: Bearer <token>` melalui interceptor saat token tersedia. Untuk ingest perangkat, kirim `X-Device-Key` hanya dari komponen perangkat yang berwenang. Tangani status HTTP 401/403/404/422/429/500 dan baca `message`, `errors`, serta `code`.

## Web (fetch, sesi dan CSRF)

Web Laravel di origin yang sama memakai cookie sesi Sanctum. `fetch` same-origin mengirim cookie secara default; jangan taruh token Sanctum di `localStorage`.

```js
const response = await fetch('/api/v1/ponds', {
  credentials: 'same-origin',
  headers: { Accept: 'application/json' },
});
```

Untuk request yang mengubah data, ambil cookie `XSRF-TOKEN` setelah sesi login, decode nilainya, lalu kirim sebagai header `X-XSRF-TOKEN`. Sertakan `Accept: application/json` dan `credentials: 'same-origin'`. Request tanpa CSRF token yang sah ditolak.

Polling lonceng memakai `GET /api/v1/alerts/recent` dengan sesi web yang sama.

## Ringkasan dashboard admin

`GET /api/v1/admin/summary` hanya dapat dipanggil admin dengan token Sanctum. Respons berisi jumlah kolam berdasarkan status `normal`, `warning`, `danger`, `offline`, dan `no_data`; perangkat (`total`, `active`, `offline`); peringatan (`active`, `unread`); serta pengguna (`total`, `active`, `admin`, `petugas`, `google_linked`). `by_status` memakai status akhir dari `PondService`; perangkat online/offline memakai `Device::isOnline()` dan batas `AIOT_DEVICE_OFFLINE_MINUTES`. Jumlah status kolam selalu mencakup total kolam. Respons tidak memuat email pengguna, `google_id`, hash, maupun kunci perangkat. `generated_at` adalah UTC berakhiran `Z`.

```powershell
curl.exe --silent --show-error `
  -H 'Accept: application/json' -H "Authorization: Bearer $token" `
  http://127.0.0.1:8000/api/v1/admin/summary
```

## Metadata login pada Pengguna admin

`GET /api/v1/users` dan `GET /api/v1/users/{user}` menambahkan `google_linked`, `last_login_at`, dan `last_login_method`. Waktu login berupa ISO 8601 UTC berakhiran `Z`; akun yang belum login memiliki `last_login_at` dan `last_login_method` bernilai `null`. Nilai `google_id` tidak pernah dikirim. Respons autentikasi (`/login`, `/auth/google`, `/me`) tetap memakai bentuk profil sebelumnya.
