-- backend/tests/ci_seed.sql
-- HANYA untuk database CI (db_cafe_acala_ci di container MySQL sementara milik GitHub Actions).
-- JANGAN dijalankan pada database asli / produksi.
--
-- Dijalankan setelah backend/database/db_cafe_acala.sql diimpor dan sebelum Newman.
-- Collection Postman terbaru membuat dan membersihkan data ujinya sendiri (SETUP/CLEANUP di tiap
-- folder), jadi seed ini sengaja kecil: hanya menyamakan satu data awal yang diasumsikan test.
--
-- Menu pilihan beranda = label signature berisi menu daftar PM.
-- Test PUB-MPL-P05 mengecek Lotus Matcha Coco, Acala Basic, dan Lotus Nut Cloudshake.
-- Di dump, menu pilihan baru berisi 2 dari menu itu (Acala Basic dan Lotus Nut Cloudshake),
-- sehingga tanpa seed ini test tersebut gagal.
-- Kalau dump diekspor ulang dengan menu pilihan yang sudah lengkap, file ini boleh dihapus
-- bersama langkah "Siapkan database CI" di .github/workflows/ci.yml.
DELETE FROM menu_pilihan;
UPDATE menu_pilihan_pengaturan SET label = 'signature' WHERE id = 1;
INSERT INTO menu_pilihan (menu_id)
SELECT id FROM menu
WHERE nama IN ('Acala Basic', 'Butterscotch Sea Salt Latte', 'Lotus Matcha Coco', 'Lotus Nut Cloudshake')
  AND status = 'aktif';
