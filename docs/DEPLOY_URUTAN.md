# Urutan Penerapan ke InfinityFree — Café Ácala

**Tidak ada langkah di sini yang sudah dijalankan.** Semua butuh persetujuan dan tindakan Anda. Lokasi folder di bawah adalah path relatif repo; letakkan di lokasi yang sama dengan file lama di `htdocs` Anda (struktur folder hosting belum diverifikasi).

## A. Yang TIDAK boleh diunggah
`backend/config/database.php` (jangan ditimpa: di hosting berisi kredensial produksi Anda dan tidak berubah di tahap ini), `backend/database/` (dump + migrasi), `backend/tests/`, `tools/`, `docs/`, `.github/`, `POINT.md`, `node_modules/`, file `.sql`/backup apa pun.

## B. File yang diunggah
| Kelompok | File |
|---|---|
| **B1 baru (unggah dulu)** | `backend/config/security_log.php`, `backend/config/app_log.php` |
| **B2 diubah (inti)** | `backend/config/response.php`, `backend/config/auth.php` |
| **B3 diubah (API publik, 12)** | `backend/api/{area,cafe,carousel,contact,event,gallery,location,menu,menu_category,operating_hours,reservation,reservation_rule}.php` |
| **B4 diubah (API admin, 8)** | `backend/api/admin/{login,logout,session,kategori,label_pilihan,menu,menu_berlabel,menu_pilihan}.php` |
| **B5 frontend** | `frontend/js/analytics.js` (baru), `frontend/js/reservasi.js`, `frontend/{index,menu,event,gallery,reservasi}.html` |
Folder `frontend/` dan `backend/` tetap pada posisi seperti sekarang di hosting.

## C. Urutan aman (website tidak terganggu)
0. **Persiapan:** (a) backup database + unduh `backend/` dan `frontend/` dari hosting via FTP sebagai titik kembali (lihat `BACKUP_RESTORE.md`); (b) jalankan GitHub Actions dan pastikan hijau (belum ada bukti sebelum run pertama); (c) lakukan uji lokal Laragon: `php backend/tests/log_selftest.php`.
1. **Migrasi database** (phpMyAdmin → tab SQL), satu per satu: `001_create_security_event_log.sql`, lalu `002_create_app_error_log.sql`. Hanya membuat 2 tabel baru; kode lama tidak terpengaruh.
2. **Unggah B1** (file baru, belum dipanggil siapa pun → aman).
3. **Unggah B2** (`response.php` dan `auth.php` berurutan dan cepat; keduanya memerlukan B1 yang sudah ada).
4. **Unggah B3 lalu B4.**
5. **Uji cepat (lihat bagian E).** Bila ada yang gagal → rollback (bagian D).
6. **Unggah B5** (`analytics.js` dahulu, lalu `reservasi.js`, lalu 5 halaman HTML). GA4 tetap tidak aktif sampai Measurement ID diisi.
7. **Aktifkan GA4:** isi ID di `analytics.js`, unggah ulang file itu saja, verifikasi di GA4 Realtime (`GA4_PANDUAN.md`).
8. Pastikan `uptime.yml` ada di branch main; jalankan sekali manual (`UPTIME_MONITORING.md`).

## D. Dampak, risiko, rollback per tindakan
| Tindakan | Dampak pada website | Risiko | Rollback |
|---|---|---|---|
| Migrasi 001/002 | Tidak ada (tabel baru) | Rendah: `IF NOT EXISTS`, tanpa FK | `DROP TABLE IF EXISTS security_event_log, app_error_log;` |
| Unggah B1 | Tidak ada | Tidak ada | Hapus 2 file |
| Unggah B2–B4 | Respons API sama; error tak terduga kini JSON `SYS-5000/5001`; `APP_DEBUG=false`; `display_errors` mati; header `X-Request-Id` di respons 500 | Sedang: kesalahan sintaks PHP (belum diuji `php -l`) bisa membuat endpoint error; diminimalkan oleh langkah 0b dan uji cepat | Unggah kembali file lama dari titik kembali 0a (B2 dan B3/B4 sekaligus) |
| Unggah B5 | Halaman memuat `analytics.js` (tidak aktif sebelum ID diisi) | Rendah | Unggah kembali HTML dan `reservasi.js` lama |
| Isi ID GA4 | Mulai mengirim data pengunjung ke Google | Privasi: sudah dibatasi daftar putih; **wajib** matikan Outbound clicks di GA4 | Kosongkan ID kembali ke `G-XXXXXXXXXX` dan unggah |
**Kenapa B1 dulu:** `response.php`/`auth.php` baru memerlukan `app_log.php`/`security_log.php`; mengunggah terbalik membuat semua API error sesaat.

## E. Uji cepat setelah langkah 4 (di browser)
1. `https://acalacne.page.gd/backend/api/cafe.php` → JSON `"success":true`.
2. Beranda, Menu, Event, Galeri, Reservasi terbuka dan data tampil.
3. (Pada komputer admin/Postman, bila bisa menjangkau) login → respons sukses; cek `security_event_log` ada `login_success`; logout → `logout_success`.
4. Buka `.../backend/api/admin/kategori.php` tanpa login → JSON 401 `ADM-4012`; muncul `admin_unauthenticated`.
5. Pastikan `app_error_log` **kosong** (tidak ada error baru).
Catatan: bila API admin tidak dapat dipanggil dari luar domain hosting (pembatasan lintas-domain InfinityFree), uji login lewat halaman di domain yang sama.

## F. Pekerjaan manual yang masih harus Anda lakukan
1. Buat akun/Property GA4, salin Measurement ID, isi di `analytics.js` (`GA4_PANDUAN.md`); matikan *Outbound clicks* dan *Form interactions*.
2. **Ganti password admin produksi** (password lama = password uji yang tertulis di repo publik) lewat phpMyAdmin (buat hash bcrypt baru, mis. di Laragon: `php -r "echo password_hash('PASSWORDBARU', PASSWORD_BCRYPT);"`) dan hapus akun uji `admin_nonaktif` di tabel `admin` produksi. Jangan tulis password baru di repo/chat.
3. Cek manual apakah `https://acalacne.page.gd/backend/database/db_cafe_acala.sql`, `/backend/tests/`, `/.git/config` bisa dibuka dari browser; bila ya, hapus dari hosting.
4. GitHub: aktifkan notifikasi email untuk Actions; (opsional) buat secret `NOTIFY_WEBHOOK_URL`.
5. Buat backup pertama + uji restore (`BACKUP_RESTORE.md`); pasang pengingat mingguan.
6. Konfirmasi versi PHP/MariaDB di panel hosting dan apakah ada fitur "Error Logs".
7. Setelah deploy: cek apakah semua baris `ip_address` sama (IP proxy) → lihat `SECURITY_LOGGING.md` bagian 8.
8. Sinkronisasi dokumen: ganti file OpenAPI dan docx Anda dengan versi di `docs/api-sync/`.

## G. Status pengujian
| Pengujian | Status |
|---|---|
| `node --check` semua file JS (frontend + `.github`) | Passed (sandbox) |
| Uji GA4 otomatis (11) | Passed (sandbox) |
| Uji uptime (13 logika + 8 Chromium sungguhan vs server lokal) | Passed (sandbox) |
| Runner uptime CLI (sehat → 0, mati → 1, URL salah → 1) | Passed (sandbox) |
| Alur `restore_test.sh` dengan mysql tiruan (8 skenario) | Passed (sandbox, bukan DB sungguhan) |
| Validasi YAML `ci.yml`, `uptime.yml` | Passed (sandbox) |
| Keseimbangan kurung PHP | Passed (sandbox); **bukan** pengganti `php -l` |
| `php -l` PHP 8.1 dan 8.3 | NOT TESTED → job `php-lint` di CI |
| `log_selftest.php` (23 pemeriksaan logger ke MySQL) | NOT TESTED → CI `api-test` |
| Newman penuh + cek isi `security_event_log` / `app_error_log` | NOT TESTED → CI `api-test` |
| Impor dump + migrasi + restore ke MariaDB 11.8 | NOT TESTED → CI `db-compat-mariadb` |
| Skrip PowerShell `restore_test.ps1` | NOT TESTED (tidak ada PowerShell di sandbox) |
| Uptime terhadap `acalacne.page.gd` (lolos verifikasi hosting) | NOT TESTED → run workflow pertama |
| Pengiriman data GA4 ke Google | Requires manual configuration (Measurement ID) |
| Migrasi dan unggah ke produksi | Requires manual (menunggu persetujuan) |
