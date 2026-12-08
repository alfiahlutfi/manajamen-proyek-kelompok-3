# Panduan Uptime Monitoring — Café Ácala

Status: kode **selesai dan diuji**: 21 uji lulus, termasuk Chromium sungguhan melawan server lokal yang meniru verifikasi browser hosting. **Belum pernah dijalankan terhadap `https://acalacne.page.gd`** karena sandbox pengembangan tidak punya akses internet; run pertama oleh GitHub Actions adalah uji nyata pertama.

## 1. Mengapa bukan UptimeRobot biasa
InfinityFree memasang "browser security system": permintaan tanpa JavaScript (cURL, Postman, Newman, sebagian besar layanan uptime) dijawab halaman verifikasi, bukan situs Anda (menurut forum resmi InfinityFree; aturan ini tidak bisa dimatikan pengguna). Monitor biasa yang hanya melihat "HTTP 200" bisa **salah mengira** halaman verifikasi sebagai situs sehat, atau menganggap diblokir = down.
Solusi di sini: **browser sungguhan (Chromium) dijalankan GitHub Actions** tiap 30 menit. Browser asli lolos verifikasi seperti pengunjung biasa, lalu isi respons diperiksa. Tidak ada penyamaran identitas dan tidak ada upaya menembus proteksi; bila verifikasi tidak lolos, hasilnya dicatat "tidak dapat disimpulkan".

## 2. Apa yang diperiksa
1. **Halaman utama** (`https://acalacne.page.gd/frontend/index.html`, sesuai tautan di Berita Acara): harus terbuka dan memuat teks "Café/Acala" (bukan sekadar HTTP 200).
2. **API publik** `/backend/api/cafe.php` dan `/backend/api/operating_hours.php` (keduanya membaca database): harus HTTP 200, JSON, `success: true`, ada `data`. Dipanggil dari konteks halaman yang sama, seperti yang dilakukan frontend.
Tidak ada endpoint health check baru, dan admin API **tidak** dipakai.

## 3. Membaca hasil
| Status | Arti | Yang perlu dilakukan |
|---|---|---|
| `OK` | Semua normal | Tidak ada |
| `DOWN_CONNECTION` | Domain tidak ditemukan / koneksi ditolak / timeout / TLS bermasalah (jenis tertulis di detail) | Website tidak terjangkau: cek panel hosting dan domain |
| `DOWN_HTTP_5XX` | Halaman utama dijawab HTTP 5xx | Server bermasalah/maintenance |
| `HTTP_ERROR_4XX` | Halaman dijawab 404 dsb. | File `index.html` hilang atau salah lokasi |
| `CONTENT_MISMATCH` | HTTP 200 tetapi isinya bukan situs Anda | Mis. halaman "account suspended"/parked: cek hosting |
| `API_ERROR_5XX` | API 5xx; `error_code` ikut dilaporkan | `SYS-5001` = database tidak terjangkau; kode lain → lihat `app_error_log` |
| `API_BAD_RESPONSE` | API 200 tetapi bukan JSON `{success:true,data}` | Ada error PHP/halaman lain: cek `app_error_log` |
| `API_NOT_FOUND` | API 404 | Lokasi folder `backend` berbeda: atur variabel `API_PATHS` |
| `API_UNREACHABLE` | Pemanggilan API gagal | Cek jaringan/hosting |
| `BLOCKED_BY_HOST` | Hosting menahan pemeriksa (verifikasi tidak lolos, atau HTTP 403/429) | **Bukan bukti down.** Hasil keseluruhan `INCONCLUSIVE` (hijau + peringatan). Cek manual lewat browser |
| `SKIPPED` | Dilewati karena tahap sebelumnya gagal/diblokir | — |
Hasil keseluruhan: `OK` (hijau), `INCONCLUSIVE` (hijau + peringatan kuning), `FAIL` (merah + email). Tiap pemeriksaan mencoba 2 kali (jeda 30 detik) sebelum menyatakan gagal, untuk mengurangi alarm palsu.

## 4. Konfigurasi (sekali saja)
1. Pastikan file `.github/workflows/uptime.yml` dan folder `.github/uptime/` ada di branch **main** (jadwal hanya berjalan dari branch default).
2. GitHub → repo → **Actions** → bila diminta, aktifkan workflows. Nama workflow: **Uptime Monitor**.
3. (Opsional) Settings → Secrets and variables → Actions → tab **Variables**: `SITE_URL` (bawaan `https://acalacne.page.gd/frontend/index.html`), `API_PATHS` (bawaan `/backend/api/cafe.php,/backend/api/operating_hours.php`), `EXPECT_TEXT`, `CHALLENGE_MARKERS`.
4. **Notifikasi email:** GitHub → foto profil → Settings → Notifications → bagian **Actions** → aktifkan "Send notifications for failed workflows only" (email + web). GitHub mengirim email ke orang yang terakhir mengubah jadwal workflow.
5. **Notifikasi chat (opsional):** buat webhook Discord/Slack, simpan di Secrets dengan nama `NOTIFY_WEBHOOK_URL`. Pesan hanya dikirim saat `FAIL`. (Dengan jadwal 30 menit, gangguan panjang = pesan berulang tiap 30 menit.)

## 5. Cara menguji
| # | Uji | Cara | Hasil yang diharapkan |
|---|---|---|---|
| 1 | Normal | Actions → Uptime Monitor → **Run workflow** (kolom kosong) | Job hijau; Summary menampilkan tabel `OK` |
| 2 | Down | Run workflow, isi `site_url` = `https://tidak-ada-acala.invalid` | Job merah, `DOWN_CONNECTION`, email gagal-workflow diterima |
| 3 | Notifikasi | Ulangi uji 2 setelah webhook dipasang | Pesan masuk di chat |
| 4 | Diblokir | Tidak bisa dipaksa; bila terjadi di jadwal nyata: hijau + peringatan kuning `INCONCLUSIVE` | Cek manual, jangan panik |
Uji di komputer sendiri (opsional, butuh Node 20): `npm i playwright && npx playwright install chromium`, lalu (PowerShell) `$env:SITE_URL="https://acalacne.page.gd"; node .github/uptime/run.js`.

## 6. Jika halaman verifikasi InfinityFree berbeda dari dugaan
Penanda halaman verifikasi (`requires javascript to work`, `/aes.js`, `slowaes`, `__test=`) berdasarkan bentuk yang umum; belum diverifikasi terhadap situs Anda. Bila hasil jadwal terus `INCONCLUSIVE` atau salah mengira halaman verifikasi sebagai konten, lihat bentuk aslinya: di PowerShell `curl.exe -s https://acalacne.page.gd/` (tanpa browser akan menampilkan halaman verifikasi), pilih satu kalimat/kata khas, lalu tambahkan ke variabel `CHALLENGE_MARKERS` (pisahkan dengan `|`).

## 7. Batasan dan risiko
- **Jadwal GitHub tidak presisi:** bisa tertunda belasan menit, dan dinonaktifkan otomatis setelah 60 hari tanpa aktivitas repo publik (aktifkan lagi lewat tab Actions, atau lakukan commit kecil).
- **Jatah hosting:** satu putaran ≈ beberapa "hit" (gambar/font tidak dimuat). 48 putaran/hari jauh di bawah batas 50.000 hit/hari InfinityFree, tetapi akses otomatis tetap mungkin melanggar kebijakan hosting; bila InfinityFree mulai memblokir, longgarkan jadwal (ubah `cron` menjadi tiap 1-2 jam) atau matikan workflow.
- **Biaya:** repo publik → menit GitHub Actions gratis.
- Pemeriksa tidak melihat sisi pengguna (kecepatan, gambar rusak) dan tidak memeriksa admin.
- **Layanan eksternal pendamping (opsional):** UptimeRobot/BetterStack dengan pemeriksaan kata kunci bisa dipasang, tetapi hampir pasti sering menerima halaman verifikasi; perlakukan alarmnya sebagai "perlu dicek manual", jangan sebagai bukti down.

## 8. Usulan health check (BELUM dibuat, butuh persetujuan Anda)
Endpoint `GET /backend/api/health.php` yang hanya menjawab `{success:true,data:{status:"ok"}}`.
- **Kebutuhan:** hanya bila ingin memisahkan "PHP hidup" dari "database hidup" (`cafe.php` sudah menguji keduanya sekaligus).
- **Risiko:** menambah permukaan publik, wajib masuk API Contract/OpenAPI/Postman, dan menambah hit hosting. Bila ditambah, **tidak boleh** menampilkan versi PHP/DB, nama host, atau pesan error.
- **Rekomendasi:** tidak diperlukan sekarang.
