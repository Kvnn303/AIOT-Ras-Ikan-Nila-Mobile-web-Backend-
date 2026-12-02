# DESIGN.md — Tema Visual Sistem AIoT RAS Nila (v2.4)

Satu tema untuk **web Laravel** dan **mobile Flutter**. Sumber kebenaran tunggal untuk warna, tipografi, komponen, dan perilaku tampilan.
Semua pasangan warna teks/latar di bagian 2 sudah dihitung kontrasnya (WCAG AA, minimal 4.5:1 untuk teks, 3:1 untuk ikon dan garis UI).
Token warna v1 tidak berubah (web dan mobile yang sudah jadi tetap valid). v2 menambah: token chip mode gelap, token `offline-bg/on`, spesifikasi komponen, layar, data, dan gerak.

**v2.4 (perubahan):** arah visual mobile dinaikkan dari "rapi" menjadi "modern dan berkesan" (6.10a, 6.12): hero dengan bentuk dekoratif air, kartu kesehatan kolam dengan cincin, kartu kolam berlapis dengan sparkline, bilah navigasi melayang, katalog gerak (6.13). **Tidak ada warna baru**; semua dari token, kontras baru dihitung di 2.3. Keputusan implementasi putaran R2 dicatat: hero menyusut saat digulir, filter chip memakai Wrap, nilai sensor tanpa hitung-naik, hitung-naik hanya untuk angka ringkasan admin.

## 1. Prinsip
1. **Data dulu.** Layar utama menjawab "apakah kolam saya aman sekarang?" dalam 2 detik. Nilai sensor selalu terlihat tanpa harus membuka layar lain.
2. **Status tidak hanya warna.** Setiap status = warna + ikon + kata (Normal / Waspada / Bahaya / Offline / Belum ada data).
3. **Hierarki jelas.** Satu hal paling penting per kartu (status), lalu nilai, lalu keterangan. Warna kuat hanya untuk status dan aksi utama.
4. **Tidak datar.** Gunakan latar tonal status, wadah ikon berwarna lembut, garis aksen kiri, jarak yang lega, bayangan lembut dua tingkat, dan bentuk dekoratif tipis (6.10a) pada kepala berwarna. Bukan bayangan tebal, bukan gradien warna baru, dan tidak ada warna di luar token.
5. **Konsisten.** Nama token, radius, jarak, istilah, dan format angka sama di web dan mobile.
6. **Jujur terhadap data.** Data lama ditandai lama. Tidak ada nilai yang ditampilkan seolah-olah terbaru. Tidak ada angka ambang yang dikarang di antarmuka: selalu dari tabel `thresholds`.
7. **Bahasa Indonesia** untuk seluruh teks antarmuka.

## 2. Warna (token)

### 2.1 Terang
| Token | Hex | Kegunaan |
|---|---|---|
| `bg` | `#F4F8F9` | latar halaman |
| `surface` | `#FFFFFF` | kartu, panel, tabel |
| `surface-alt` | `#E9F1F3` | latar kecil, baris selang-seling, kerangka (skeleton) |
| `border` | `#D5E2E5` | garis tipis |
| `text` | `#0F2A2E` | teks utama |
| `text-muted` | `#4A6468` | teks sekunder |
| `primary` | `#0B6E78` | tombol utama, tautan, tab aktif |
| `primary-contrast` | `#FFFFFF` | teks di atas primary |
| `primary-tint` | `#0B6E78` pada 12% di atas `surface` (= `#E2EEEF`) | wadah ikon tonal, latar item terpilih |
| `normal` / `normal-bg` / `normal-on` | `#157A43` / `#DDF3E6` / `#0F5C33` | status normal |
| `warning` / `warning-bg` / `warning-on` | `#8A5A00` / `#FFF1CC` / `#6B4500` | status waspada |
| `danger` / `danger-bg` / `danger-on` | `#B3261E` / `#FDE3E1` / `#8C1D18` | status bahaya |
| `offline` / `offline-bg` / `offline-on` | `#5F6F73` / `#E7EDEE` / `#44575B` | perangkat offline / belum ada data |
| `chart-normal-band` | `#157A43` 12% opasitas | pita rentang normal pada grafik |
| `chart-line` | `#0B6E78` | garis data |
| `chart-warning-fill` | `#E0A100` | isi grafik (bukan teks) |

Aturan pemakaian: teks pada latar `*-bg` memakai `*-on` (atau `text` / `text-muted`). Warna dasar status (`normal`, `warning`, `danger`, `offline`) dipakai untuk ikon, garis aksen, dan teks di atas `surface`. Jangan memakai `offline` untuk teks di atas `offline-bg` (kontras 4.43, gagal); pakai `offline-on`.

### 2.2 Gelap
| Token | Hex |
|---|---|
| `bg` | `#0B1A1D` |
| `surface` | `#12272B` |
| `surface-alt` | `#183338` |
| `border` | `#254249` |
| `text` | `#E6F1F2` |
| `text-muted` | `#9DB5B9` |
| `primary` | `#4FC3CF` (teks di atasnya `#06282C`) |
| `primary-tint` | `#4FC3CF` pada 16% di atas `surface` (= `#1C4045`) |
| `normal` / `normal-bg` / `normal-on` | `#4CC38A` / `#123D2A` / `#8FE3B4` |
| `warning` / `warning-bg` / `warning-on` | `#F2B84B` / `#4A3600` / `#F6CB72` |
| `danger` / `danger-bg` / `danger-on` | `#FF8A80` / `#4D1B18` / `#FFB4AB` |
| `offline` / `offline-bg` / `offline-on` | `#8FA3A7` / `#263438` / `#B8C7CA` |

### 2.3 Kontras yang sudah dihitung (rasio)
| Pasangan | Terang | Gelap |
|---|---|---|
| `text` / `surface` | 15.1 | 13.49 |
| `text-muted` / `surface` | 6.34 | 7.21 |
| `text-muted` / `surface-alt` | 5.53 | 6.21 |
| `primary` / `surface` | 5.97 | 7.43 |
| teks di atas `primary` | 5.97 (putih) | 7.45 (`#06282C`) |
| `normal` / `surface` | 5.39 | 7.02 |
| `warning` / `surface` | 5.93 | 8.69 |
| `danger` / `surface` | 6.54 | 6.81 |
| `offline` / `surface` | 5.24 | 5.90 |
| `normal` / `normal-bg` | 4.63 | 5.49 |
| `warning` / `warning-bg` | 5.28 | 6.45 |
| `danger` / `danger-bg` | 5.37 | 6.19 |
| `*-on` / `*-bg` (chip) | 6.4 sampai 8.3 | 7.4 sampai 8.3 |
| `text-muted` / `*-bg` | 5.2 sampai 5.6 | 5.4 sampai 6.6 |
| `primary` / `primary-tint` | 5.04 | 5.37 |

Tambahan v2.4 (bentuk dekoratif di atas kepala berwarna, lapisan putih/tinta di atas `primary`):
| Pasangan | Terang | Gelap |
|---|---|---|
| teks 100% di atas `primary` + lapisan 8% | 5.04 (putih) | 6.56 (`#06282C`) |
| teks 100% di atas `primary` + lapisan 12% | 4.69 | 6.08 |
| teks 85% di atas `primary` + lapisan 8% | **4.12 (GAGAL)** | 5.00 |
| teks 85% di atas `primary` + lapisan 12% | **3.87 (GAGAL)** | 4.69 |

Aturan turunan: bentuk dekoratif memakai putih (terang) atau `#06282C` (gelap) dengan opasitas **maksimal 8%**. Di mode terang, teks sekunder 85% tidak boleh berada di atas bentuk dekoratif (4.12 gagal): tempatkan bentuk di area tanpa teks (pojok kanan, sisi bawah) atau pakai teks 100% di atasnya. Teks sekunder 85% di atas `primary` polos tetap 4.79 (lolos).

Perubahan warna apa pun wajib dihitung ulang dan tabel ini diperbarui.

Pemetaan ke backend: `normal | warning | danger` berasal dari `ThresholdEvaluator`. `offline` bila perangkat tidak mengirim data lebih lama dari batas yang dikonfigurasi (`config/aiot.php`, default 5 menit). `Belum ada data` bila kolam belum pernah menerima pembacaan.

## 3. Tipografi
Keluarga **Inter** (web: berkas lokal via npm; Flutter: `google_fonts` atau aset lokal). Angka parameter memakai angka tabular (`font-variant-numeric: tabular-nums`; Flutter: `FontFeature.tabularFigures()`).

| Peran | Ukuran / berat | Dipakai untuk |
|---|---|---|
| Nilai parameter besar | 32 / 700 | kartu parameter di detail kolam |
| Nilai parameter ubin | 20 / 700 | ubin parameter di kartu kolam |
| Judul layar | 22 / 600 | judul halaman |
| Judul kartu | 16 / 600 | nama kolam, nama parameter di kartu |
| Isi teks | 14 / 400 | deskripsi, daftar |
| Label / chip | 12 / 600 | chip status, label ubin |
| Keterangan, waktu | 12 / 400 | waktu pembaruan, rentang normal |

Satuan memakai 12 / 500 `text-muted`, sejajar baseline dengan nilai. Teks tidak boleh lebih kecil dari 12.

## 4. Bentuk, jarak, ikon
- Grid 4 px. Jarak umum 8, 12, 16, 24. Jarak samping layar mobile 16, jarak antarkartu 12.
- Radius: kartu 16, ubin 12, tombol dan input 12, chip penuh (pil), wadah ikon bulat.
- Bayangan sangat ringan, hanya pada kartu yang bisa ditekan; utamakan garis `border` 1 px.
- **Garis aksen kiri** 4 px berwarna status pada kartu kolam dan kartu peringatan.
- **Wadah ikon tonal**: lingkaran 36 px (ubin: 28 px) berlatar `primary-tint`, ikon 20 px berwarna `primary`. Pada kartu berstatus, wadah ikon memakai `*-bg` status.
- Ikon: satu set garis tipis (web: Lucide inline lewat `<x-icon>`; Flutter: `lucide_icons` atau Material Symbols Outlined). Ukuran 16, 20, 24. Ikon tanpa label wajib punya teks alternatif.
- Ikon status: Normal = centang bulat, Waspada = segitiga tanda seru, Bahaya = oktagon tanda seru, Offline = awan/wifi dicoret, Belum ada data = jam atau garis putus-putus.
- Ikon parameter: pH = `droplet`/`flask`, Suhu = `thermometer`, Amonia = `wind`, Kekeruhan = `eye`/`waves`, Oksigen terlarut (DO) = `gauge`, Level air = `ruler`/`waves`.
- Ikon web yang dipakai: `activity`, `alert-triangle`, `bell`, `check-circle`, `chevron-down`, `clock`, `cpu`, `fish`, `home`, `log-out`, `menu`, `moon`, `settings`, `sun`, `users`, `wifi-off`, `x-circle`, ditambah ikon parameter di atas.

## 5. Data dan bahasa

### 5.1 Status dan prioritas
Status akhir sebuah kolam (satu sumber, dipakai kartu kolam dan jalur ringkasan, di web dan mobile):
1. **Belum ada data**: belum pernah ada pembacaan.
2. **Offline**: perangkat tidak mengirim data lebih dari batas offline.
3. **Bahaya**: ada parameter berstatus `danger`.
4. **Waspada**: ada parameter berstatus `warning`.
5. **Normal**: semua parameter yang ada berstatus `normal`.

Kolam Offline atau Belum ada data tidak pernah dihitung Normal. Jumlah kartu ringkasan = total kolam. Saat Offline, nilai terakhir tetap ditampilkan tetapi redup dengan label **"Data terakhir"** dan waktu pembacaannya.

### 5.2 Parameter
Enam parameter, urutan tetap: pH, Suhu, Amonia, Kekeruhan, Oksigen terlarut (DO), Level air. Satuan dan format angka diambil dari `SensorParameter` (backend), tidak ditulis ulang di antarmuka. Rentang normal ditampilkan dari tabel `thresholds` (nilai kosong = tidak ada batas di sisi itu, tampil "maks 8,5" atau "min 5,0"). Jika ambang batas belum bisa dimuat, rentang disembunyikan, bukan diganti angka tebakan.

### 5.3 Format angka dan waktu
- Desimal memakai koma (locale `id_ID`): `7,2`. Berlaku di web dan mobile. Pemisah ribuan titik.
- Waktu ditampilkan dalam **WIB (Asia/Jakarta)**, format 24 jam `08:33`. Data disimpan UTC; konversi hanya saat tampil.
- Waktu relatif dalam bahasa Indonesia: "baru saja", "11 menit lalu", "2 jam lalu", "kemarin", "3 hari lalu". Di kartu: `Diperbarui 08:33 · 11 menit lalu`.
- Tanggal panjang: `Rabu, 18 November 2026`.

### 5.4 Teks (microcopy)
- Status: Normal, Waspada, Bahaya, Offline, Belum ada data.
- Pesan peringatan: "pH terlalu rendah (5,8)", "Suhu terlalu tinggi (33,1 °C)". Pola: `{Parameter} terlalu {rendah|tinggi} ({nilai})`.
- Spanduk detail kolam: "Semua parameter normal", "1 parameter perlu perhatian", "Bahaya: {pesan}", "Perangkat offline sejak 08:33".
- Kosong: "Belum ada data dari perangkat". Galat: "Gagal memuat data" + tombol "Coba lagi". Tidak ada kode galat mentah di layar.

## 6. Komponen

### 6.1 StatusChip (satu komponen, web dan mobile)
Pil: ikon 14 + kata, latar `*-bg`, teks/ikon `*-on`, tinggi 24 (besar: 32 dengan teks 14/600). Tidak pernah berupa warna saja.

### 6.2 Kartu kolam
Anatomi (atas ke bawah):
1. Baris judul: nama kolam (16/600) kiri, StatusChip besar kanan.
2. Lokasi (14, `text-muted`, ikon pin).
3. Baris pembaruan: `Diperbarui 08:33 · 11 menit lalu` (12, `text-muted`); jika Offline: `Data terakhir 08:33`.
4. Grid ubin parameter 2 x 3 (6.3).
5. Baris bawah: jumlah peringatan aktif (ikon + angka; merah bila > 0) dan status perangkat (titik + Online/Offline).
Latar kartu `*-bg` status dengan opasitas 40%, garis aksen kiri 4 px warna status, `border` 1 px. Status Normal memakai latar `surface` biasa (tidak diwarnai) agar warna hanya muncul bila ada yang perlu perhatian. Dapat ditekan, membuka detail kolam.

### 6.3 Ubin parameter (ringkas)
Tinggi 72. Wadah ikon tonal 28, nama (12/600 `text-muted`), nilai 20/700 + satuan, titik status 8 px di pojok kanan atas (dengan ikon kecil bila Waspada/Bahaya). Latar `surface`; bila Waspada/Bahaya latar `*-bg`. Offline: nilai `text-muted` + label "Data terakhir" pada kartu induk.

### 6.4 Kartu parameter (detail kolam)
Anatomi: wadah ikon 36 + nama (16/600) + StatusChip mini; nilai 32/700 + satuan; **rentang normal** ("Normal 6,5 sampai 8,5"); **bilah posisi** (tinggi 8, rentang normal berlatar `normal-bg`, penanda posisi nilai berwarna status; di luar rentang penanda menempel di tepi dengan panah); sparkline 24 jam (tinggi 40, garis `chart-line`, tanpa sumbu); baris waktu pembaruan. Dua kolom di mobile lebar >= 360, satu kolom jika lebih sempit. Dapat ditekan membuka Riwayat parameter itu.

### 6.5 Spanduk status kolam
Penuh lebar di atas detail kolam: latar `*-bg`, ikon besar 28, judul (16/600, `*-on`), keterangan satu baris (14, `text`). Satu spanduk saja; bila ada beberapa masalah, tampilkan yang terparah dan "+N lainnya".

### 6.5a Jalur ringkasan (Beranda dan Dasbor)
Lima ubin kecil: Normal, Waspada, Bahaya, Offline, Belum ada data (yang bernilai 0 tetap tampil, redup). Tiap ubin: ikon status, angka 24/700, label 12. Jumlah kelimanya = total kolam. Di web satu baris. Di mobile: lebar >= 480 px kelima ubin sama lebar dalam satu baris tanpa gulir; lebar < 480 px boleh digulir horizontal dengan ubin kelima terlihat sebagian sebagai petunjuk (peek), ujung kanan **tidak boleh terpotong tanpa petunjuk**. Ubin menimpa tepi bawah kepala (6.10 butir 2) dan saat diketuk mengisi filter status (6.5b).

### 6.5b Filter status Beranda (keputusan R2)
Deretan chip filter (Semua, Normal, Waspada, Bahaya, Offline, Tanpa data) memakai **Wrap** (membungkus ke baris berikutnya), bukan gulir horizontal. Chip terpilih berubah halus (warna `primary-tint` + ikon centang, ukuran naik sedikit) dan memberi haptik `selectionClick`. Mengganti filter menganimasikan daftar (cross-fade). Menampilkan jumlah hasil ("3 kolam").

### 6.6 Item peringatan
Garis aksen kiri warna level, ikon level, pesan (14/600), nama kolam + parameter (12), waktu relatif (12), titik penanda belum dibaca. Dikelompokkan: Bahaya, Waspada, Selesai (peringatan yang sudah ditutup, redup dengan centang). Aksi "Tandai dibaca" lewat geser atau tombol.

### 6.7 Grafik pemantauan (web dan mobile)
Tujuan: petugas bisa membaca "apakah nilainya aman, naik atau turun, dan kapan mulai bermasalah" dalam 3 detik, dan bisa menelusuri sendiri tanpa petunjuk.

**Bentuk.** Grafik garis, satu parameter per grafik (satuan berbeda: dilarang dua sumbu Y). Banding beberapa parameter = panel bertumpuk (small multiples) dengan sumbu waktu yang sama dan crosshair tersinkron, maksimal 3 panel. Tidak ada pie/donat/3D.

**Isi grafik (urutan lapisan, bawah ke atas):**
1. Pita rentang normal (`chart-normal-band`), berlabel "Normal 6,5 sampai 8,5" di tepi kanan atas pita.
2. Pita offline: periode tanpa data > 3 kali interval diarsir `offline-bg` berlabel "Offline", garis diputus (tidak disambung lurus).
3. Garis ambang Waspada dan Bahaya: 1 px putus-putus warna `warning` / `danger`, label di ujung kanan (dari tabel `thresholds`, tidak dikarang). Hanya yang relevan dengan rentang sumbu yang digambar.
4. Garis data: 2 px, `chart-line`, sambungan membulat.
5. Penanda titik di luar normal: lingkaran >= 8 px dengan cincin 2 px warna `surface`; Waspada = belah ketupat `warning`, Bahaya = segitiga `danger` (bentuk berbeda, bukan hanya warna).
6. Penanda nilai terkini di ujung kanan: titik 8 px + angka nilai (teks `text`, bukan warna seri).

**Sumbu dan teks.** Grid hairline 1 px solid `border`, sangat samar, hanya horizontal. Sumbu Y: 4 sampai 5 angka bulat bersih, satuan di judul sumbu, dimulai dari batas yang masuk akal (bukan selalu 0) tetapi **selalu mencakup** pita normal dan ambang. Sumbu X: 4 sampai 6 label waktu WIB (24 jam: `08:00`; 7 hari: `Sel 17`; 30 hari: `17 Nov`). Teks sumbu 12 px `text-muted`. Teks tidak pernah memakai warna seri.

**Ukuran.** Mobile: tinggi 240 (potret), bisa landscape layar penuh lewat tombol "Perbesar". Web: tinggi 320 sampai 400, lebar penuh kartu. Area sentuh/arah mouse jauh lebih besar dari garisnya.

**Interaksi (wajib, ramah pengguna):**
- **Crosshair + satu tooltip.** Garis vertikal tipis mengikuti pointer dan menempel ke titik data terdekat; tooltip menampilkan: waktu (WIB, lengkap), **nilai (huruf besar tebal) + satuan**, chip status, dan selisih terhadap rentang normal bila di luar ("0,7 di bawah batas"). Nilai memimpin, label mengikuti.
- **Mobile:** sentuh-tahan lalu geser untuk menelusuri (scrub). Tooltip **tidak melayang di bawah jari**: tampil sebagai bilah baca tetap di atas grafik (waktu + nilai + status). Gulir halaman tidak terganggu saat jari menggeser vertikal. Geser dua jari atau cubit untuk memperbesar rentang waktu; tombol "Reset" muncul saat diperbesar.
- **Web:** seret area pada grafik untuk memperbesar (zoom) rentang waktu; tombol "Reset zoom". Roda mouse + Ctrl untuk zoom. Panah kiri/kanan memindah crosshair, Home/End ke awal/akhir; nilai dibacakan lewat `aria-live`.
- **Kontrol di satu baris di atas grafik:** segmen rentang `24 jam | 7 hari | 30 hari` (+ "Kustom" di web dengan pemilih tanggal berisi preset); pemilih parameter (chip, gulir horizontal di mobile); tombol `Grafik | Tabel`; tombol unduh CSV (web).
- **Tampilan Tabel**: alternatif aksesibel yang memuat semua titik (waktu, nilai, status) dengan paginasi; sama sumber datanya.
- **Ringkasan di atas grafik**: Nilai terkini (besar) + Min / Rata-rata / Maks untuk rentang yang tampil, ikut berubah saat zoom.
- **Legenda**: seri tunggal tidak perlu kotak legenda (judul menyebut parameter); pita, ambang, dan penanda diterangkan lewat label langsung dan keterangan kecil "Normal / Waspada / Bahaya" dengan ikon.

**Keadaan.** Memuat ulang (ganti rentang/parameter): grafik lama tetap tampil dengan opasitas turun, tanpa lompatan tata letak. Pertama kali: kerangka berbentuk grafik. 0 data: keadaan kosong ("Belum ada data pada rentang ini") dengan tombol "Ubah rentang". 1 titik: titik besar + nilai, bukan grafik kosong. Galat: spanduk kecil + "Coba lagi", data lama tetap terlihat.

**Teknis.** Web: Chart.js lokal dengan plugin kecil buatan sendiri untuk crosshair, pita, dan garis ambang (tanpa dependensi baru). Mobile: `fl_chart` (touch tooltip, extra lines, range annotation). Warna dari token, mode gelap memakai nilai gelap. Data seri dari `/readings/series` (bucket otomatis menurut rentang; ≤ 300 titik digambar). Sumber status titik = `ThresholdEvaluator`, bukan dihitung ulang di klien dengan angka sendiri.

### 6.8 Keadaan khusus
- **Memuat**: kerangka (skeleton) berbentuk komponen asli dengan `surface-alt`, bukan spinner di tengah layar kosong. Spinner hanya untuk aksi singkat. Memuat ulang data yang sudah tampil: pertahankan tampilan lama dengan opasitas turun.
- **Kosong**: ikon besar tonal, judul, satu kalimat penjelas.
- **Galat**: ikon, "Gagal memuat data", tombol "Coba lagi"; data lama tetap tampil bila ada, dengan spanduk kecil "Menampilkan data tersimpan".
- **Tanpa jaringan**: spanduk kecil di atas, data terakhir tetap terlihat.

### 6.9 Notifikasi (web dan mobile)
Prinsip: petugas tahu ada masalah **tanpa harus membuka halaman peringatan**, dan tidak dibanjiri. Satu peringatan aktif = satu notifikasi (tidak berulang selama masih aktif, sesuai aturan backend); saat parameter pulih muncul satu notifikasi "Pulih".

**Tingkat:** Bahaya (`danger`, ikon oktagon), Waspada (`warning`, ikon segitiga), Pulih (`normal`, ikon centang bulat). Format pesan: `{Kolam}: {Parameter} terlalu {rendah|tinggi} ({nilai} {satuan})`, waktu WIB, tombol "Lihat kolam".

**Web:**
- Ikon lonceng di bilah atas dengan lencana jumlah belum dibaca (`99+` maksimum), warna lencana = tingkat terparah yang belum dibaca. Panel dropdown berisi 5 terbaru + "Lihat semua".
- Toast pojok kanan atas (bawah di layar kecil) saat peringatan baru masuk: **Bahaya tetap tampil sampai ditutup** (`role="alert"`); Waspada 8 detik; Pulih 5 detik. Maksimal 3 toast sekaligus, sisanya digabung "+N peringatan baru".
- Judul tab menampilkan jumlah (`(2) AIoT RAS`). Opsional dan nonaktif secara bawaan: suara pendek dan Notifikasi Browser (izin diminta hanya saat petugas menyalakannya di pengaturan).
- Pembaruan lewat polling ringan tiap 30 detik (jeda saat tab tersembunyi, segera cek saat tab aktif lagi). Tidak ada WebSocket pada Tahap 1.

**Mobile:**
- Tab Peringatan berlencana jumlah belum dibaca. Spanduk dalam aplikasi meluncur dari atas saat peringatan baru masuk (warna `*-bg`, ikon, pesan, ketuk untuk membuka kolam), Bahaya bertahan sampai digeser/ditutup, getar singkat untuk Bahaya bila diizinkan.
- Polling tiap 30 detik saat aplikasi di latar depan. **Notifikasi saat aplikasi tertutup membutuhkan push (FCM) dan build Android; itu tahap terpisah (2C), bukan bagian Tahap 1 ini.** Antarmuka harus siap: saluran notifikasi Android "Bahaya" (penting tinggi), "Waspada" (biasa), "Pulih" (rendah).
- Ikon dan warna selaras tema: ikon aplikasi = glyph ikan/air putih di atas `primary` (`#0B6E78`); ikon notifikasi kecil monokrom putih; aksen notifikasi = warna tingkat; tab bawah: aktif = ikon terisi + pil `primary-tint` + label `primary`, tidak aktif = garis tipis `text-muted`; `theme-color` dan `background_color` manifes/web memakai `primary` dan `bg`.

**Konsistensi:** angka lencana web dan mobile dari sumber yang sama (peringatan belum dibaca milik pengguna). "Tandai dibaca" di satu tempat tampak di tempat lain setelah polling berikutnya.

### 6.10 Gaya aplikasi mobile (kesan profesional, tidak datar)
Tanpa warna baru. Semua dari token; kontras sudah dihitung.

1. **Kepala berwarna (hero header)** pada Beranda, Detail kolam, dan Detail parameter: blok `primary` selebar layar, sudut bawah radius 24, tinggi 120 sampai 160 (disesuaikan dengan skala teks sistem, tidak pernah memotong isi). **Di Beranda kepala menyusut saat digulir** menjadi bilah ramping setinggi bilah aplikasi (judul singkat, lonceng berlencana, tombol segarkan); tanggal, baris pembaruan, dan chip peran memudar. Margin kiri-kanan kepala sama dengan margin halaman.
   Isi: lencana logo kecil, sapaan/judul, tanggal-jam WIB. Teks utama putih penuh (terang) atau `#06282C` penuh (gelap). Teks sekunder di atas kepala:
   putih 85% atau lebih di mode terang (kontras 4.79), `#06282C` 85% atau lebih di mode gelap (5.52). Jangan lebih pucat.
2. **Kartu menimpa kepala** (overlap): jalur ringkasan status dan kartu kolam pertama naik 24 sampai 32 px menimpa tepi bawah kepala, berlatar `surface`, garis `border`, bayangan sangat ringan.
   Kartu kaca di dalam kepala (bila dipakai) memakai putih 12% (kontras putih 4.69). Jangan 16% atau lebih.
3. **Hierarki bagian**: judul bagian 16/600 + tautan kecil "Lihat semua" (primary) di kanan; jarak antarbagian 24; jarak antarkartu 12.
4. **Kartu yang bisa ditekan**: riak (ink) dan sedikit mengecil (0.97) saat ditekan, 120 ms; bayangan ringan; panah kecil di kanan sebagai petunjuk bisa dibuka.
5. **Navigasi bawah (melayang)**: kapsul `surface` dengan garis `border`, bayangan tingkat tinggi, margin 12 dari tepi layar dan dari dasar, radius 24, tinggi 64. Pil `primary-tint` di bawah ikon aktif bergeser halus (150 sampai 200 ms) ke tab yang dipilih; ikon terisi saat aktif; **label tetap tampil untuk semua tab** (keterbacaan); lencana peringatan dengan warna level terparah. Konten halaman diberi padding bawah agar tidak tertutup kapsul. State tab dipertahankan (tidak memuat ulang).
6. **Kerangka (skeleton) bergerak halus** (berkilau lambat, mati bila "kurangi animasi"), dan transisi antar layar 200 ms (geser halus, bukan loncat).
7. **Keadaan kosong/galat**: ikon besar dalam lingkaran tonal 72 px, judul, satu kalimat, tombol primer "Coba lagi".
8. **Splash/masuk**: layar masuk memakai kepala berwarna dengan lencana logo besar, kartu formulir menimpa kepala. Tidak ada animasi menghitung naik atau konfeti.
9. **Haptik** ringan (opsional, bila diizinkan): ganti tab, peringatan Bahaya baru, tarik-untuk-segarkan selesai.
10. **Konsistensi**: satu skala jarak (4, 8, 12, 16, 24, 32), satu gaya kartu, satu gaya chip; tidak ada layar yang terlihat "dibuat oleh orang lain".

### 6.10a Bahasa visual v2.4 (mobile): modern dan berkesan
Tujuan: aplikasi terasa seperti produk konsumen kelas atas, tanpa menambah warna. Semua hanya memakai token, bentuk, jarak, bayangan, dan gerak.

1. **Bentuk dekoratif air pada kepala berwarna.** Dua sampai tiga lingkaran konsentris atau gelombang tipis di pojok kanan atas kepala, digambar dengan `CustomPaint` (bukan gambar), putih 8% (terang) atau `#06282C` 8% (gelap). Aturan kontras ada di 2.3: bentuk tidak boleh berada di bawah teks sekunder 85% pada mode terang. Statis (tidak beranimasi) kecuali gerak masuk sekali (fade 400 ms). Bukan ilustrasi, bukan maskot, bukan gradien.
2. **Kartu kesehatan kolam (cincin ringkasan)** menimpa kepala (6.10 butir 2), berlatar `surface`: cincin (arc) besar 96 sampai 112 px dengan segmen per status memakai warna dasar status (`normal`, `warning`, `danger`, `offline`) di atas `surface` (kontras lolos, 2.3). Di tengah cincin: "3/4" (nilai 24/700) dan kata "Normal" (12/600). Di samping cincin: rincian jumlah per status dengan ikon + kata. Segmen digambar sekali saat pertama tampil (400 ms), statis bila "kurangi animasi". Cincin bukan satu-satunya penanda: angka dan kata selalu tampil. Jumlah segmen = total kolam; kolam Offline dan Belum ada data tidak pernah dihitung Normal (5.1).
3. **Kartu kolam berlapis** (melengkapi 6.2): sudut radius 16, garis aksen kiri 4 px warna status, ubin parameter 2 x 3 dengan wadah ikon tonal 28 px, nilai 20/700 + satuan, dan **sparkline mini** 40 x 16 di ubin hanya bila data seri sudah tersedia tanpa permintaan tambahan (jangan menambah panggilan jaringan per ubin). Status Normal memakai latar `surface`; Waspada/Bahaya memakai `*-bg` 40% (6.2). Baris bawah: peringatan aktif + Online/Offline + `Diperbarui 08:33 · 11 menit lalu`; titik denyut "live" hanya saat perangkat Online dan animasi diizinkan.
4. **Hierarki tipografi tegas.** Judul bagian 16/600, angka ringkasan 24/700, nilai parameter 20/700 (kartu) dan 32/700 (detail), label 12/600; satu angka dominan per kartu. Jarak antarbagian 24, antarkartu 12; ruang napas lebih lega daripada v2.3 (padding kartu 16, bukan 12).
5. **Bayangan lembut dua tingkat.** Rendah (kartu, ubin yang bisa ditekan) dan tinggi (bilah navigasi melayang, tombol aksi mengambang). Bayangan memakai tinta `text` pada opasitas rendah; di mode gelap diganti garis `border` yang lebih terang (bayangan tidak terlihat di latar gelap).
6. **Ikon.** Satu keluarga garis tipis di seluruh aplikasi (4.): ikon parameter di setiap ubin, ikon status di setiap chip dan ubin ringkasan, ikon besar tonal pada keadaan kosong/galat.
7. **Dilarang:** gambar atau ilustrasi dari aplikasi lain, maskot, gradasi warna di luar token, animasi menghitung-naik pada nilai sensor, konfeti, dan elemen yang hanya dibedakan oleh warna.

### 6.11 Layar pembuka (splash) dan pengaturan notifikasi (mobile)
**Splash dalam aplikasi** (Flutter): latar `primary` penuh layar, lencana logo original di tengah (wadah membulat radius 12, garis `border`, tidak diedit),
nama "AIoT RAS Monitoring Kolam" (putih penuh / `#06282C` penuh di mode gelap), keterangan kecil "Memeriksa sesi..." (putih 85% / `#06282C` 85%),
penunjuk memuat tipis di bawah (garis, bukan spinner besar). Tampil minimal 1,0 detik dan maksimal sampai pemeriksaan sesi selesai (batas 8 detik, lalu ke layar masuk
dengan pesan jika server tidak terjangkau). Transisi ke layar berikutnya memudar 200 ms. Tidak ada animasi menghitung, tidak ada konfeti. Hormati "kurangi animasi".
Rute sesudah splash: sudah login -> Beranda; belum -> Masuk; token kedaluwarsa -> Masuk dengan pesan "Sesi berakhir, silakan masuk lagi".
**Splash web (Flutter Web)**: layar pemuat murni CSS di web/index.html selama Flutter memuat: latar `primary`, nama aplikasi, garis kemajuan tipis; hilang saat aplikasi siap.
**Splash bawaan Android** (sebelum Flutter jalan) ditunda bersama tahap Android.

**Pengaturan notifikasi** (tab Akun, bagian "Notifikasi"):
- Sakelar "Spanduk peringatan di dalam aplikasi" (default hidup), "Getar untuk Bahaya" (default hidup), "Bunyi" (default mati; hanya bila sudah didukung).
- Pilihan tingkat: "Bahaya saja" / "Waspada dan Bahaya" (default) / "Semua termasuk Pulih".
- Bisu sementara: "Senyapkan 1 jam" (spanduk tidak muncul; lencana tetap bertambah; Bahaya tetap tercatat).
- Pengaturan disimpan di perangkat (penyimpanan lokal) dan berlaku segera. Tanpa menyimpannya ke server pada Tahap 1.
**Pusat notifikasi** (tab Peringatan): kelompok per hari, "Tandai semua dibaca", ketuk item membuka Detail kolam dan menandai dibaca, status "Pulih" tampil sebagai item hijau.
Notifikasi "Pulih" muncul sekali saat peringatan ditutup (resolved) dan hanya bila tingkat yang dipilih mencakupnya.
Kode notifikasi dipisah di balik satu antarmuka (mis. NotificationService) sehingga implementasi dalam-aplikasi sekarang bisa ditambah implementasi
notifikasi sistem (kanal Android, FCM) pada tahap 2C tanpa mengubah layar.

### 6.12 Layar-layar dan keadaan v2.4
- **Beranda**: kepala menyusut (6.10 butir 1) berisi sapaan + nama, tanggal-jam WIB, lonceng berlencana, tombol segarkan; kartu kesehatan kolam (6.10a butir 2) menimpa kepala; jalur ringkasan (6.5a) dan filter (6.5b); daftar kartu kolam (6.10a butir 3); bilah navigasi melayang.
- **Detail kolam**: kepala berwarna (judul + chip), spanduk status (6.5), kartu parameter (6.4) dengan sparkline, grafik (6.7) dengan segmen rentang yang hanya menampilkan rentang yang didukung endpoint seri, tautan ke Riwayat dengan kolam dan parameter terpilih.
- **Peringatan**: item muncul berurutan sekali, geser/tombol "Tandai dibaca" dengan haptik, lencana tab dan lonceng berkurang dengan transisi.
- **Kelola (admin)**: kartu ringkasan 2 kolom dengan angka hitung-naik (satu-satunya tempat hitung-naik), daftar dengan pencarian (debounce 300 ms), filter Wrap, saklar optimistis dengan pembatalan otomatis dan pesan, tombol Simpan dengan keadaan memuat, snackbar berikon.
- **Keadaan memuat/kosong/galat**: 6.8, dengan skeleton berkilau lambat dan ikon tonal 72 px.

### 6.13 Katalog gerak (mobile)
Semua gerak hormati "kurangi animasi" (durasi 0, tanpa geser, hasil akhir langsung benar). Durasi: cepat 150 ms, dasar 250 ms, lambat 400 ms; jeda antar item (stagger) 40 ms; kurva masuk `easeOutCubic`, transisi `easeInOut`. Gerak masuk dimainkan **sekali** per pemasangan layar, tidak berulang saat menggulir.
| Pola | Aturan |
|---|---|
| Masuk berurutan | fade + geser naik 12 px, jeda 40 ms per item, sekali |
| Tekan kartu/tombol | skala 0.97, 120 ms, area sentuh >= 44 px |
| Tombol proses | label diganti spinner, ukuran tetap, nonaktif selama proses |
| Perubahan status | cross-fade ikon + kata (AnimatedSwitcher), tidak hanya warna |
| Nilai sensor berubah | cross-fade atau sorot latar halus sekitar 600 ms **plus** penanda teks kecil; **tanpa hitung-naik** |
| Angka ringkasan admin | boleh hitung-naik <= 400 ms, nilai akhir selalu tepat |
| Titik "live" | denyut halus hanya saat Online; statis bila animasi dimatikan; dapat dimatikan di tes |
| Transisi layar | fade/geser 200 ms |
| Ukuran berubah (banner galat, dll.) | animasi ukuran bila durasi > 0; bila durasi 0, render langsung (tanpa AnimatedSize) |
| Haptik | selectionClick (ganti tab/filter), mediumImpact (aksi destruktif/Bahaya); aman bila tidak didukung |

## 7. Layar mobile
Navigasi bawah 4 tab: Beranda, Riwayat, Peringatan, Akun. Lebar konten maks 480 px, di tengah pada layar lebar. Hanya Petugas Kolam yang memakai aplikasi (tampilan data saja, tanpa kontrol).

```
BERANDA                          DETAIL KOLAM
Halo, Petugas       [segarkan]   <  Kolam Demo RAS 1     [chip]
Rabu, 18 Nov · 08:44             [ SPANDUK STATUS penuh lebar ]
[Normal][Waspada][Bahaya][Off]   Diperbarui 08:33 · 11 menit lalu
+-- kartu kolam --------------   [pH 7,2   ] [Suhu 28 C ]
| Kolam Demo RAS 1   [chip]  |   [Amonia   ] [Kekeruhan ]
| Diperbarui 08:33           |   [DO       ] [Level air ]
| [pH][Suhu][Amonia]         |   (tiap kartu: nilai, rentang,
| [Kek][DO][Level]           |    bilah posisi, sparkline)
| 0 peringatan | Online      |   Peringatan kolam ini
+----------------------------+
```
- **Riwayat**: pilih kolam, pilih parameter (chip gulir), pilih rentang, ringkasan Min/Rata-rata/Maks, grafik, daftar pembacaan.
- **Peringatan**: tab Aktif / Selesai, dikelompokkan per level.
- **Akun**: kartu profil (nama, email, peran), tema (Ikuti sistem / Terang / Gelap), versi aplikasi, keluar (dengan konfirmasi).
- Tarik-untuk-segarkan di Beranda, Detail, Peringatan.

## 8. Layar web
Sidebar kiri 240 px (Dasbor, Kolam, Riwayat, Peringatan; khusus admin: Perangkat, Ambang Batas, Pengguna), bilah atas (judul halaman, tombol tema, nama + peran). Layar < 768 px: sidebar menjadi drawer. Dasbor memakai jalur ringkasan (6.5a) + kartu kolam (6.2) yang sama dengan mobile. Detail kolam memakai kartu parameter (6.4) dalam grid 3 kolom di >= 1024 px. Halaman admin: tabel dengan pencarian, filter, paginasi, form per kolom dengan galat di bawah kolom, dialog konfirmasi untuk hapus/putar kunci. Web wajib nyaman dari 360 sampai 1440 px.

## 9. Gerak dan aksesibilitas
- Gerak halus: transisi 150 sampai 250 ms (easing standar); **nilai sensor tidak "menghitung naik"** (hitung-naik hanya untuk angka ringkasan admin, 6.13). Hormati pengaturan "kurangi animasi" (tanpa transisi, tanpa denyut).
- Penanda "baru diperbarui": kedipan lembut satu kali pada nilai yang berubah, hanya bila animasi diizinkan.
- Target sentuh minimal 44 x 44 px. Fokus keyboard terlihat (cincin `primary` 2 px, offset 2 px) di web.
- Pembaca layar: kartu kolam dibaca sebagai satu kalimat ("Kolam Demo RAS 1, status Offline, 0 peringatan aktif, diperbarui 11 menit lalu"). Ubin dan kartu parameter: "pH 7,2, Normal".
- Ukuran teks sistem sampai 130% tidak boleh memotong nilai parameter (gunakan pembungkusan, bukan elipsis, pada nilai).
- Tidak ada informasi yang hanya dibedakan oleh warna.

## 10. Implementasi

**Tailwind (web)**: simpan token sebagai variabel CSS; mode gelap mengganti nilai lewat kelas `dark` pada `<html>`.
```css
:root{--bg:#F4F8F9;--surface:#FFFFFF;--surface-alt:#E9F1F3;--border:#D5E2E5;--text:#0F2A2E;--muted:#4A6468;
--primary:#0B6E78;--primary-tint:#E2EEEF;
--normal:#157A43;--normal-bg:#DDF3E6;--normal-on:#0F5C33;
--warning:#8A5A00;--warning-bg:#FFF1CC;--warning-on:#6B4500;
--danger:#B3261E;--danger-bg:#FDE3E1;--danger-on:#8C1D18;
--offline:#5F6F73;--offline-bg:#E7EDEE;--offline-on:#44575B;}
.dark{--bg:#0B1A1D;--surface:#12272B;--surface-alt:#183338;--border:#254249;--text:#E6F1F2;--muted:#9DB5B9;
--primary:#4FC3CF;--primary-tint:#1C4045;
--normal:#4CC38A;--normal-bg:#123D2A;--normal-on:#8FE3B4;
--warning:#F2B84B;--warning-bg:#4A3600;--warning-on:#F6CB72;
--danger:#FF8A80;--danger-bg:#4D1B18;--danger-on:#FFB4AB;
--offline:#8FA3A7;--offline-bg:#263438;--offline-on:#B8C7CA;}
```
Catatan: web yang sudah jadi memakai nama token sendiri di `app.css` (mis. `--color-primary`); pemetaan nama boleh berbeda selama nilai hex identik dengan tabel ini.

**Flutter (mobile)**: satu berkas `lib/theme/app_theme.dart` memuat token ini sebagai `ThemeData` terang dan gelap dengan `ThemeMode.system`. Warna status diambil dari `ThemeExtension` sendiri (`StatusColors`: `base`, `bg`, `on` per status), bukan dari `ColorScheme` bawaan. Komponen bersama (`StatusChip`, `ParameterTile`, `ParameterCard`, `PondCard`, `StatusBanner`, `SummaryStrip`, `AlertItem`, `EmptyState`, `ErrorState`, `SkeletonBox`) di `lib/shared/widgets/`.

## 11. Aturan pelaksanaan
- Berkas ini milik pengguna dan Claude. Antigravity/OpenCode **tidak boleh mengubah atau menimpanya**; jika menemukan masalah (kontras, token hilang), laporkan saja.
- Jangan menambah warna di luar token. Jika perlu warna baru, tambahkan ke berkas ini dahulu beserta hitungan kontrasnya.
- Status selalu lewat satu komponen bersama (`StatusChip`) di web dan mobile.
- Tanpa CDN di web: font, ikon, dan Chart.js lokal lewat npm/Vite.
- Tidak mengarang angka (ambang batas, satuan, nilai contoh) di antarmuka produksi.
- Tes visual minimal: terang dan gelap, lebar 360 px, ukuran teks 130%, keadaan memuat/kosong/galat/offline, dan data satu titik.

## 12. Daftar periksa mutu tampilan (sebelum melapor selesai)
1. Beranda menampilkan nilai enam parameter tiap kolam tanpa membuka layar lain.
2. Jumlah kartu ringkasan = total kolam; kolam Offline tidak ada di Normal.
3. Data lama berlabel "Data terakhir"; waktu dalam WIB.
4. Setiap status punya ikon dan kata.
5. Rentang normal berasal dari `thresholds`, bukan tertulis di kode.
6. Mode terang dan gelap terbaca; tidak ada teks di bawah kontras 4.5:1.
7. Lebar 360 px tanpa gulir horizontal (kecuali jalur ringkasan).
8. Grafik tetap bermakna untuk 0, 1, dan banyak titik data.
9. Tidak ada hex di luar token (`findstr` hex lama pada `resources` dan `lib` kosong).
10. Grafik: pita normal, garis ambang, penanda bentuk berbeda, crosshair + tooltip, zoom/scrub, tombol Grafik/Tabel, ringkasan Min/Rata-rata/Maks, dan keadaan 0/1/banyak titik semuanya ada di web dan mobile.
11. Notifikasi: lonceng + toast + lencana (web), spanduk + lencana tab (mobile), Bahaya tidak hilang sendiri, tidak ada notifikasi ganda untuk peringatan yang sama.
12. Ikon dan warna: ikon tab, status, dan aplikasi memakai token; tidak ada ikon berwarna di luar token.
14. Splash (6.11): tampil minimal 1,0 detik, rute sesudahnya benar (login/masuk/sesi berakhir), teks kontras, hormati kurangi animasi; pengaturan notifikasi tersimpan dan berlaku segera.
13. Mobile (6.10): kepala berwarna dengan kartu menimpa, hierarki bagian, kartu yang bisa ditekan, navigasi bawah, skeleton, dan keadaan kosong/galat konsisten di semua layar.
15. Mobile v2.4 (6.10a, 6.13): kepala menyusut tanpa menutupi konten dan tanpa overflow pada skala teks 1,0 dan 1,3; cincin kesehatan kolam menampilkan angka + kata (bukan hanya warna); jalur ringkasan tidak terpotong tanpa petunjuk; filter memakai Wrap; bentuk dekoratif tidak melanggar kontras; bilah navigasi melayang tidak menutupi konten; nilai sensor tanpa hitung-naik; gerak masuk sekali dan patuh "kurangi animasi".
