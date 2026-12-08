# Panduan Security Event Logging — Café Ácala

Status: kode **selesai**; pemeriksaan sintaks PHP, uji API, dan CI **belum dijalankan** (lingkungan pengembangan tidak memiliki PHP/MySQL). Tabel **belum dibuat di produksi** — menunggu persetujuan dan langkah manual Anda.

## 1. Cara kerja singkat
Setiap kejadian keamanan admin ditulis ke tabel `security_event_log`. Mencatat **tidak pernah memblokir atau merusak** login/logout: bila tabel belum ada atau DB bermasalah, pencatatan dilewati diam-diam. Autentikasi (PHP Session + Cookie) **tidak diubah**. Tidak ada endpoint untuk membaca log; lihat lewat phpMyAdmin.

## 2. Mengaktifkan di produksi (butuh persetujuan Anda)
Urutan lengkap dan aman untuk SEMUA fitur ada di `docs/DEPLOY_URUTAN.md` (jangan unggah file backend satu per satu tanpa membacanya, karena `response.php` dan `auth.php` saling bergantung dengan file logger). Ringkasan:
1. phpMyAdmin → pilih database produksi → tab **SQL** → tempel isi `backend/database/migrations/001_create_security_event_log.sql` → **Go**. Hanya membuat 1 tabel baru; tidak menyentuh data lain.
2. Unggah `backend/config/security_log.php`, `backend/config/auth.php`, `backend/api/admin/login.php`, `logout.php`, `session.php`.
3. Uji (bagian 5).
**Rollback:** kembalikan 4 file lama (kode tetap jalan tanpa logger), lalu bila perlu `DROP TABLE IF EXISTS security_event_log;`.
Urutan 1→2 membuat log langsung terisi; urutan 2→1 juga aman (log baru mulai tercatat setelah tabel ada).

## 3. Jenis kejadian
| `event_type` | Severity | Arti |
|---|---|---|
| `login_success` | info | Login admin berhasil (`admin_id` terisi) |
| `login_failed` | warning | Username/password salah (`detail`: `unknown_user` atau `wrong_password`) |
| `login_repeated_failure` | critical | ≥5 login gagal dari IP yang sama dalam 15 menit (maks. 1 baris per 15 menit per IP). **Hanya dicatat, belum memblokir.** |
| `login_inactive_account` | warning | Password benar tetapi akun nonaktif (403) |
| `logout_success` | info | Logout berhasil |
| `admin_unauthenticated` | warning | Endpoint admin diakses tanpa sesi valid (`detail`: `no_session_cookie`, `invalid_session`, `session_expired`). Maks. 1 baris/menit per IP+endpoint. `GET /api/admin/session` sengaja tidak dicatat karena normal dipanggil tiap halaman dibuka. |
| `admin_probe_suspected` | critical | ≥8 akses tanpa sesi dari IP yang sama dalam 10 menit |
| `admin_foreign_origin` | warning | Permintaan ke API admin dari Origin yang tidak ada di `ADMIN_ALLOWED_ORIGINS` dan bukan situs sendiri (bisa juga tanda lupa menambah domain/port saat pengembangan). Hanya dicatat. |

## 4. Kolom tabel dan alasannya
| Kolom | Isi / alasan |
|---|---|
| `id` | Nomor urut baris |
| `created_at` | Waktu kejadian (jam server database) |
| `event_type`, `severity` | Jenis dan tingkat kejadian untuk penyaringan cepat |
| `http_status` | Status HTTP yang dikirim ke klien |
| `admin_id` | Akun yang terkait, bila dikenal (tanpa FK agar log tetap ada walau akun dihapus) |
| `identifier_hash` | 16 karakter pertama hash SHA-256 dari username yang **tidak dikenal**. Username asli tidak disimpan karena orang sering salah mengetik password di kolom username. Gunakan untuk melihat apakah username yang sama dicoba berulang |
| `ip_address` | Sumber permintaan (untuk mendeteksi pola serangan) |
| `http_method`, `endpoint` | Apa yang diakses (path saja, tanpa query string) |
| `user_agent` | 160 karakter pertama, ASCII saja (membedakan bot/browser) |
| `request_id` | ID per request; akan dipakai juga oleh application log agar bisa dikaitkan |
| `detail` | Kode alasan singkat, bukan data pengguna |

**Tidak pernah disimpan:** password, hash password, cookie, session ID, token, isi body request.

## 5. Skenario pengujian manual (setelah diunggah)
| # | Langkah | Hasil yang diharapkan di tabel |
|---|---|---|
| 1 | Login dengan akun benar | `login_success`, `admin_id` terisi |
| 2 | Login dengan password salah | `login_failed` / `wrong_password` |
| 3 | Login dengan username ngawur | `login_failed` / `unknown_user`, `identifier_hash` terisi, `admin_id` kosong |
| 4 | Ulangi login salah 5× cepat | 5 baris `login_failed` + 1 baris `login_repeated_failure` |
| 5 | Logout | `logout_success` |
| 6 | Buka endpoint admin (mis. `/api/admin/kategori`) tanpa login | `admin_unauthenticated` |
| 7 | Buka halaman publik biasa | **Tidak ada** baris baru |
Pastikan login/logout tetap berfungsi seperti biasa dan respons JSON tidak berubah.

## 6. Melihat dan menganalisis log (phpMyAdmin → tab SQL)
```sql
-- 50 kejadian terbaru
SELECT created_at, event_type, severity, http_status, admin_id, ip_address, endpoint, detail
FROM security_event_log ORDER BY id DESC LIMIT 50;

-- Hanya yang mencurigakan, 7 hari terakhir
SELECT created_at, event_type, ip_address, endpoint, detail FROM security_event_log
WHERE severity IN ('warning','critical') AND created_at >= NOW() - INTERVAL 7 DAY ORDER BY id DESC;

-- IP dengan login gagal terbanyak
SELECT ip_address, COUNT(*) AS gagal, MIN(created_at) AS pertama, MAX(created_at) AS terakhir
FROM security_event_log WHERE event_type = 'login_failed'
GROUP BY ip_address ORDER BY gagal DESC LIMIT 20;

-- Siapa login dan kapan
SELECT created_at, admin_id, ip_address FROM security_event_log WHERE event_type = 'login_success' ORDER BY id DESC LIMIT 20;
```
**Yang perlu diwaspadai:** baris `critical`; `login_success` dari IP yang tidak Anda kenal setelah banyak `login_failed`; `login_success` di jam tak wajar.

## 7. Retensi
Log lebih tua dari **90 hari** dihapus otomatis (maks. 500 baris per pembersihan; terpicu sesekali saat ada penulisan log, karena cron tidak tersedia). Ubah di `SECURITY_LOG_RETENTION_DAYS`. Pembersihan manual: `DELETE FROM security_event_log WHERE created_at < NOW() - INTERVAL 90 DAY;`.

## 8. Keterbatasan
- **Alamat IP:** memakai `REMOTE_ADDR`. Bila setelah uji **semua** baris menunjukkan IP yang sama (IP proxy hosting), isi `SECURITY_LOG_TRUSTED_IP_HEADER` di `security_log.php` hanya setelah memastikan header itu diisi hosting. Belum diverifikasi di InfinityFree.
- Percobaan login berulang **dicatat, belum diblokir** (pemblokiran akan mengubah perilaku login → perlu persetujuan terpisah).
- Bila database mati total, kejadian tidak bisa tercatat.
- IP adalah data pribadi: akses phpMyAdmin hanya untuk pengelola, dan retensi dibatasi 90 hari.
