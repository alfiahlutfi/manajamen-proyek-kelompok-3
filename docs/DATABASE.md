# Basis Data dan Skrip Migrasi — Cafe Acala

Basis data: MySQL 8.0.30 (lokal) dan MariaDB 11.8 (InfinityFree). Total **14 tabel**: 12 tabel inti + 2 tabel log.

## 1. Isi folder `backend/database/`
| Berkas | Fungsi |
|---|---|
| `migrations/000_create_schema.sql` | **Skrip migrasi dari nol**: membuat 12 tabel inti (struktur saja, tanpa data) |
| `migrations/001_create_security_event_log.sql` | Menambah tabel log keamanan |
| `migrations/002_create_app_error_log.sql` | Menambah tabel log error aplikasi |
| `db_cafe_acala.sql` | **Dump** (potret struktur + data contoh) untuk pengembangan dan CI. Bukan skrip migrasi |
Semua migrasi memakai `IF NOT EXISTS`, jadi aman dijalankan ulang dan tidak mengubah database yang sudah ada isinya.

## 2. Menjalankan dari nol (database kosong)
Terminal Laragon, dari folder proyek (urutan wajib 000 → 001 → 002):
```
mysql -u root -e "CREATE DATABASE db_cafe_acala CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
for %f in (backend\database\migrations\*.sql) do mysql -u root db_cafe_acala < %f
```
(Linux/macOS: `for f in backend/database/migrations/*.sql; do mysql -u root db_cafe_acala < "$f"; done`)
Cek hasil: `mysql -u root db_cafe_acala -e "SHOW TABLES"` → harus ada **14 tabel**.
Lewat phpMyAdmin: buat database kosong → tab **Import** → impor `000`, lalu `001`, lalu `002`.
Setelah itu tabel masih kosong; isi data lewat Admin API atau gunakan data contoh (bagian 3).

## 3. Variasi
- **Dengan data contoh (pengembangan):** pada database kosong, impor `db_cafe_acala.sql` (sudah berisi struktur 12 tabel + data), lalu `001` dan `002`. Jangan menjalankan `000` setelahnya (tidak perlu).
- **Database produksi yang sudah berjalan:** hanya `001` dan `002` yang perlu dijalankan (`000` aman tetapi tidak melakukan apa pun karena tabelnya sudah ada). **Jangan** mengimpor `db_cafe_acala.sql` ke produksi.
- **Data asli tidak ada di repositori.** Dump hanya berisi data contoh.

## 4. Skema dan hubungan antar tabel
Gambar ERD (14 tabel, termasuk 2 tabel log pada bagian 5): `docs/erd_cafe-acala.jpg`.

| Tabel | Fungsi | Relasi (foreign key) |
|---|---|---|
| `admin` | Akun admin | — |
| `cafe` | Profil, kontak, media sosial café | 1 cafe → N `operating_hours` |
| `operating_hours` | Jam operasional per hari | `cafe_id` → `cafe.id` (hapus cafe = jam ikut terhapus) |
| `area` | Area/ruang untuk reservasi | 1 area → N `reservation_rule` |
| `reservation_rule` | Aturan reservasi per area | `id_area` → `area.id` (cascade) |
| `event` | Event café | 1 event → 1 `carousel` (unik) |
| `carousel` | Event pilihan di beranda | `id_event` → `event.id` (cascade) |
| `menu_category` | Kategori menu | 1 kategori → N `menu` |
| `menu` | Daftar menu | `category_id` → `menu_category.id` (**RESTRICT**: kategori yang masih punya menu tidak bisa dihapus) |
| `menu_pilihan` | Menu pilihan (Our Signature) di beranda | `menu_id` → `menu.id` (cascade, relasi 1:1) |
| `menu_pilihan_pengaturan` | Label yang ditampilkan di Menu Pilihan | — |
| `gallery` | Foto galeri | — |
Reservasi **tidak** disimpan di database (diarahkan langsung ke WhatsApp), sehingga tidak ada tabel transaksi reservasi.

## 5. Tabel log (tanpa foreign key, sengaja)
| Tabel | Isi |
|---|---|
| `security_event_log` | Login berhasil/gagal, logout, akses admin tanpa sesi, Origin asing |
| `app_error_log` | Error backend (exception, gagal koneksi DB, respons 5xx) |
Kolom `admin_id` dan `request_id` hanya penghubung logis; tanpa FK agar log tetap tersimpan walau akun dihapus dan pencatatan tidak bisa gagal karena aturan relasi.

## 6. Rollback skema
Perubahan skema **tidak ikut mundur** saat kode dimundurkan.
- `001`/`002`: `DROP TABLE IF EXISTS security_event_log, app_error_log;` (hanya menghapus tabel log; kode lama tetap jalan tanpa tabel ini).
- `000`: jangan di-drop pada produksi (berisi data inti). Pulihkan dari backup (`docs/BACKUP_RESTORE.md`).
Selalu **backup dahulu** sebelum menjalankan migrasi di produksi.

## 7. Pengujian otomatis
Job CI `db-compat-mariadb` menjalankan `000` → `001` → `002` pada MariaDB 11.8 yang kosong, lalu membandingkan kolom, indeks, dan foreign key-nya dengan database hasil dump. Bila skema migrasi berbeda dari dump, CI gagal.
