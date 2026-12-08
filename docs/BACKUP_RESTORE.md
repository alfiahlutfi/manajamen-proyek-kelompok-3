# Panduan Backup dan Restore Database — Café Ácala

Status: **prosedur dan skrip siap**. Alur skrip uji restore sudah diuji dengan `mysql` tiruan (semua kasus pengaman benar); uji dengan MariaDB 11.8 sungguhan akan dijalankan CI (job "Kompatibilitas MariaDB 11.8"). **Belum ada backup produksi yang pernah dibuat/diuji**; dokumen ini tidak menandakan backup sudah berjalan.

## 1. Kenyataan InfinityFree (jangan berasumsi lebih)
- Tidak ada backup otomatis dari hosting untuk Anda (menurut forum resmi InfinityFree, backup harus dikelola sendiri).
- Tidak ada cron job/SSH yang dapat diandalkan; akses MySQL dari luar hosting dibatasi. Jadi **satu-satunya cara realistis: ekspor manual lewat phpMyAdmin**, dijadwalkan lewat pengingat di kalender.
- Data yang perlu diamankan ada dua: (a) **database**, dan (b) **folder `backend/uploads/`** (foto menu hasil unggahan admin; tidak ada di database). Kode sudah aman di GitHub.

## 2. Membuat backup (±3 menit)
1. Login panel hosting → buka **phpMyAdmin** → klik nama database produksi di kiri.
2. Tab **Export** → pilih **Custom**.
3. **Tables:** pilih semua. (Tabel log `security_event_log` dan `app_error_log` boleh hanya *Structure* bila besar.)
4. **Output:** Compression **gzipped**; Save as file.
5. **Format-specific options:** biarkan SQL; "Export type" = INSERT.
6. **Object creation options:** centang **Add DROP TABLE / VIEW / PROCEDURE / FUNCTION / EVENT / TRIGGER statement** (membuat dump siap-restore). **Jangan** centang "Add CREATE DATABASE / USE statement" (skrip uji menolak dump yang memuatnya).
7. Klik **Export**. Folder foto: unduh `backend/uploads/` lewat FTP (FileZilla) ke folder yang sama dengan backup database.

**Penamaan file:** `acala_db_TAHUN-BULAN-TANGGAL_JAMMENIT.sql.gz` (contoh `acala_db_2026-12-06_2000.sql.gz`); foto: `acala_uploads_2026-12-06.zip`.
**Checksum (agar tahu file tidak rusak):** PowerShell `Get-FileHash .\acala_db_2026-12-06_2000.sql.gz -Algorithm SHA256`; simpan nilainya di catatan.

## 3. Menyimpan dengan aman
Backup berisi hash password admin dan alamat IP di log. Repo GitHub ini **publik**, jadi:
- **Jangan** commit backup ke GitHub (`.gitignore` sudah memblokir `*.sql.gz`, `/backups/`) dan **jangan** simpan di `htdocs`/folder web hosting.
- Simpan **dua salinan** di tempat berbeda: (1) penyimpanan cloud pribadi (Google Drive/OneDrive dengan akun yang dilindungi 2FA), (2) flashdisk/harddisk. Untuk file yang diunggah ke cloud, sebaiknya dibungkus ZIP berpassword (7-Zip, AES-256); simpan passwordnya terpisah dari file.

## 4. Frekuensi dan retensi
| Kapan | Alasan |
|---|---|
| **Mingguan** (mis. Minggu malam) | Batas kehilangan data maksimal ±1 minggu |
| **Sebelum setiap deploy/migrasi** | Titik kembali bila ada masalah |
| Setelah perubahan besar konten (menu/foto) | Menghindari kerja ulang |
Retensi: simpan **4 backup mingguan terakhir + 1 backup per bulan selama 3 bulan**; hapus yang lebih lama. Jangan hapus backup lama sebelum uji restore backup yang baru berhasil.

## 5. Menguji restore (WAJIB, minimal bulanan dan pada backup pertama)
Uji ini memakai database **sementara di komputer Anda**, tidak menyentuh produksi, lalu menghapusnya sendiri.
**Windows + Laragon (PowerShell, di folder proyek):**
```powershell
.\tools\db\restore_test.ps1 -Dump "D:\backup\acala_db_2026-12-06_2000.sql.gz" `
  -MysqlExe "C:\laragon\bin\mysql\mysql-8.0.30-winx64\bin\mysql.exe"
```
(sesuaikan folder versi MySQL Laragon Anda; bila ada password root tambahkan `-Password "..."`).
**Linux/macOS/CI:** `bash tools/db/restore_test.sh backup.sql.gz` (variabel `MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_USER`, `MYSQL_PWD` bila perlu).
**Hasil yang diharapkan:** `Impor selesai tanpa error`, 12 tabel wajib `OK` (admin dan cafe ≥ 1 baris), `HASIL: RESTORE LULUS`, lalu `Database sementara ... dihapus`. Kode keluar `0`. Skrip menolak: host `infinityfree`, nama database uji yang tidak diawali `acala_restore_test`, dan dump berisi `CREATE DATABASE`/`USE`.
**Bila gagal:** `Unknown collation: utf8mb4_uca1400_ai_ci` → dump dari MariaDB 11.x memakai collation yang tidak dikenal MySQL 8.0.30. Perbaiki: (PowerShell) `(Get-Content backup.sql) -replace 'utf8mb4_uca1400_ai_ci','utf8mb4_unicode_ci' | Set-Content backup_fix.sql`, lalu uji `backup_fix.sql`. (Tabel dari migrasi kami sudah memakai `utf8mb4_unicode_ci` eksplisit.)

## 6. Restore ke produksi (HANYA darurat; butuh keputusan Anda)
Restore menimpa data produksi dengan data saat backup: **perubahan setelah backup hilang**.
1. Ekspor kondisi **sekarang** (walau rusak) sebagai backup tambahan.
2. Pastikan file backup lulus uji restore (bagian 5).
3. phpMyAdmin → pilih database produksi → tab **Import** → pilih file `.sql.gz` (phpMyAdmin menerima `.gz`/`.zip`) → Go. Dump siap-restore memuat `DROP TABLE`, jadi tabel lama diganti.
4. Bila file melewati batas unggah phpMyAdmin hosting (batas belum diverifikasi), ekspor per kelompok tabel atau ekspor tanpa tabel log.
5. Buka situs dan uji login admin.
Restore foto: unggah ulang isi `acala_uploads_*.zip` ke `backend/uploads/` lewat FTP.
Rollback restore: impor backup tambahan dari langkah 1.

## 7. Kompatibilitas
Lokal/CI utama: MySQL 8.0.30; produksi: MariaDB 11.8.10. CI membuktikan dump, seed, dan semua migrasi dapat diimpor ke MariaDB 11.8 dan aman diulang (job `db-compat-mariadb`); hasilnya baru tersedia setelah workflow berjalan di GitHub.

## 8. Jadwal pengerjaan yang disarankan (kalender)
Minggu 20.00: backup mingguan + simpan 2 salinan · Tanggal 1 tiap bulan: uji restore · Sebelum deploy: backup tambahan.
