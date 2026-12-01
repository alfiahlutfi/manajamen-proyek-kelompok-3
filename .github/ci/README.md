# Berkas pendukung CI

Workflow utama ada di `.github/workflows/ci.yml`. Folder ini berisi berkas yang dipakainya.

| Berkas | Fungsi | Kapan perlu diubah |
|---|---|---|
| `router.php` | Meniru `backend/api/.htaccess` untuk server PHP bawaan (`/api/cafe` -> `cafe.php`). | Ada endpoint di luar `/api/` atau aturan `.htaccess` berubah. |
| `newman_summary.js` | Membuat ringkasan hasil Newman di tab Actions dan memastikan jumlah request yang jalan sama dengan isi folder. | Jarang. Nama folder diatur di `ci.yml` (`FOLDER_OTOMATIS`). |
| `check_frontend.py` | Mengecek file lokal yang dirujuk HTML (hanya peringatan). | Mau dijadikan pemblokir: ubah `WARN_ONLY = False`. |

Berkas CI lain ada di `backend/tests/`:

- `postman/Cafe_Acala_API.postman_collection.json` : Collection Postman. CI hanya menjalankan folder `01 - AUTOMATED TESTS`.
- `postman/make_fixtures.php` : membuat 12 foto uji untuk request upload (nama dan ukuran harus sama dengan yang dicek test).
- `ci_seed.sql` : data awal kecil untuk database CI. HANYA untuk database CI.

Menjalankan sendiri di Laragon: impor `db_cafe_acala.sql` dan `ci_seed.sql` ke database UJI,
buat foto uji dengan `php backend/tests/postman/make_fixtures.php <folder>`, isi Working directory
Postman dengan folder itu, lalu Run folder `01 - AUTOMATED TESTS`.
