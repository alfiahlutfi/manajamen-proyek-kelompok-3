# Panduan Application Error Logging — Café Ácala

Status: kode **selesai**. Pemeriksaan PHP (`php -l`), uji logger ke database, dan uji CI **belum dijalankan** (sandbox pengembangan tidak punya PHP/MySQL). Skrip uji disiapkan dan akan dijalankan GitHub Actions.

## 1. Cara kerja
- Setiap kesalahan server (respons 5xx), exception yang tak tertangkap, kegagalan koneksi database, dan fatal error dicatat ke tabel `app_error_log` (terpisah dari `security_event_log`).
- Pengunjung **tidak pernah** melihat detail: hanya pesan umum dan `error_code` dengan format API yang sama (`{success,message,error_code,data}`).
- Log ditulis **setelah** respons terkirim dan dibungkus try/catch: gagal mencatat tidak bisa menggagalkan request.
- Respons 500 membawa header `X-Request-Id` (12 karakter). ID yang sama tersimpan di `app_error_log.request_id` dan `security_event_log.request_id`, jadi satu kejadian bisa ditelusuri lintas tabel.

## 2. Kode error baru (satu-satunya perubahan yang terlihat klien)
| Kode | Kapan | Dikirim ke klien? |
|---|---|---|
| `SYS-5000` | Exception tak tertangkap di endpoint mana pun | Ya (HTTP 500, "Terjadi kesalahan pada server") |
| `SYS-5001` | Gagal menyambung ke database | Ya (HTTP 500, pesan sama) |
| `SYS-5002` | Fatal error PHP | **Tidak**, hanya di log |
Sebelumnya kasus ini menghasilkan halaman error PHP mentah (bisa membocorkan path/host). Kode lain (`ARE-5002`, `MNU-5010`, dst.) tidak berubah.

## 3. Apa yang dicatat dan tidak dicatat
Dicatat: waktu, tingkat (`warning`/`error`/`fatal`), `error_code`, kelas exception, kode SQLSTATE/driver, pesan **yang sudah disanitasi**, file (relatif terhadap `backend/`) dan baris, method, endpoint (tanpa query string), status HTTP, request ID.
Disanitasi/dibuang: isi di dalam tanda kutip (nilai data, nama tabel), nama host/database/user DB, path server. **Tidak** menyimpan stack trace, query SQL, password, cookie, session ID, token, atau isi body/formulir.

## 4. Pengaturan `APP_DEBUG`
- Di repo sekarang `const APP_DEBUG = false;` (aman untuk produksi). Dengan nilai ini PHP tidak menampilkan error ke pengunjung (`display_errors` dimatikan) dan `?simulate_error=1` tidak aktif.
- CI otomatis mengubahnya menjadi `true` di salinannya (langkah `sed`) agar test `simulate_error` tetap jalan. **Jangan ubah teks `const APP_DEBUG = false;`** (CI mencarinya persis).
- Untuk pengujian lokal di Laragon, ubah sementara ke `true`, lalu kembalikan sebelum commit/unggah.

## 5. Mengaktifkan di produksi (butuh persetujuan Anda; lihat `docs/DEPLOY_URUTAN.md`)
1. phpMyAdmin → database produksi → tab **SQL** → tempel `backend/database/migrations/002_create_app_error_log.sql` → Go (hanya membuat 1 tabel baru, aman diulang).
2. Unggah file sesuai urutan di `DEPLOY_URUTAN.md`.
**Rollback:** unggah kembali file lama; bila perlu `DROP TABLE IF EXISTS app_error_log;`.

## 6. Melihat dan menganalisis (phpMyAdmin → tab SQL)
```sql
-- 50 error terbaru
SELECT created_at, severity, error_code, exception_class, exception_code, message, file, line, endpoint, http_status, request_id
FROM app_error_log ORDER BY id DESC LIMIT 50;

-- Error terbanyak 7 hari terakhir (mana yang paling sering terjadi)
SELECT error_code, endpoint, COUNT(*) AS jumlah, MAX(created_at) AS terakhir
FROM app_error_log WHERE created_at >= NOW() - INTERVAL 7 DAY
GROUP BY error_code, endpoint ORDER BY jumlah DESC;

-- Telusuri satu kejadian dari X-Request-Id (ganti nilainya)
SELECT 'app' AS tabel, created_at, error_code AS kejadian, endpoint FROM app_error_log WHERE request_id = 'a1b2c3d4e5f6'
UNION ALL
SELECT 'security', created_at, event_type, endpoint FROM security_event_log WHERE request_id = 'a1b2c3d4e5f6';
```
**Cara menelusuri laporan pengguna:** minta pengguna/admin membuka DevTools (F12) → tab Network → klik request yang gagal → tab Headers → salin `X-Request-Id` → cari di query ketiga.
**Cara membaca:** `exception_code` `42S02/1146` = tabel tidak ada; `23000/1062` = data ganda; `HY000/2002` = database tidak terjangkau. `file` + `line` menunjuk blok kode yang menangkap error.

## 7. Retensi
Log lebih tua dari **60 hari** dihapus otomatis (maks. 500 baris per pembersihan, terpicu sesekali saat ada penulisan log karena cron tidak tersedia). Error identik (kode + endpoint + pesan) dalam 60 detik dicatat sekali; maksimum 500 baris per jam. Ubah di konstanta `APP_LOG_*` pada `backend/config/app_log.php`.

## 8. Skenario pengujian
| # | Skenario | Hasil yang diharapkan | Status |
|---|---|---|---|
| 1 | CI: `simulate_error` memicu respons 500 nyata | Baris di `app_error_log` (severity `error`, status 500, request_id terisi) | NOT TESTED (dijalankan CI) |
| 2 | CI: `php backend/tests/log_selftest.php` | 23 pemeriksaan PASS (sanitasi, dedupe, fail-safe tabel hilang, DB-down) | NOT TESTED (dijalankan CI) |
| 3 | Laragon: `APP_DEBUG=true`, buka `/backend/api/cafe.php?simulate_error=1` | JSON 500 `CAF-5001`; baris baru di `app_error_log`; header `X-Request-Id` ada | NOT TESTED |
| 4 | Laragon: ubah sementara `DB_NAME` ke nama yang tidak ada, buka endpoint apa pun | JSON 500 `SYS-5001` "Terjadi kesalahan pada server" (tanpa detail); **tidak** ada baris baru (DB tak bisa ditulis); kembalikan `DB_NAME` | NOT TESTED |
| 5 | Produksi setelah deploy: buka endpoint publik biasa | Respons normal seperti sebelumnya, tidak ada baris baru | Requires manual |
Perintah lokal (Laragon, terminal di folder proyek): `php backend/tests/log_selftest.php` setelah mengimpor migrasi 001 dan 002 ke database uji (skrip menolak host InfinityFree).

## 9. Keterbatasan
- Bila **database yang mati**, kesalahan tidak bisa ditulis ke tabel; hanya `error_log()` PHP yang berjalan. Apakah InfinityFree menyediakan akses ke file `error_log` belum diverifikasi (cek panel hosting). Kejadian seperti itu ditangkap oleh pemantauan uptime (`SYS-5001` muncul sebagai `API_ERROR_5XX`).
- `fastcgi_finish_request()` hanya dipakai bila tersedia di server; bila tidak, penulisan log tetap terjadi setelah respons selesai disusun namun klien bisa menunggu beberapa milidetik lebih lama.
- Blok `catch` yang tidak memanggil `error_log()` sebelumnya tidak dicatat (hanya 31 blok yang sudah punya `error_log` yang dihubungkan); kegagalan lain tetap tertangkap lewat penangan global.
