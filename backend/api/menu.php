<?php
// GET /api/menu.php
// Mode yang didukung:
//   ?featured=1         -> menu pilihan untuk beranda (card 4.1).
//     Opsional: &label=best_seller | signature | new   (menyaring menu pilihan berdasarkan label)
//   ?category_id={id}   -> daftar menu berdasarkan kategori untuk halaman Menu (card 9.1.1).
//   ?id={id}            -> detail satu menu untuk pop-up detail menu (card 9.2.1).
// Card 14.6.3: menu pilihan (?featured=1) membaca menu pilihan yang disimpan admin (card 14.6.1), dan daftar nilai label
// yang divalidasi dibaca dari enum kolom menu.label (sumber yang sama dengan API admin label_pilihan).
// Jika featured=1 dan category_id dikirim bersamaan, mode featured yang dipakai.
// Urutan prioritas mode: featured, category_id, id.
// Mode lain (mis. daftar semua menu tanpa kategori) dikerjakan di card terpisah:
// tambahkan di bawah blok yang sudah ada, jangan mengubah blok card sebelumnya.

require_once __DIR__ . '/../config/response.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../config/menu_helper.php';   // daftar_enum_label() dan MENU_PILIHAN_MAX (maksimal 4 menu pilihan)

/**
 * Menu pilihan = menu yang disimpan admin sebagai menu pilihan beranda (tabel menu_pilihan, card 14.6.1),
 * berstatus aktif, pada KATEGORI AKTIF, diurutkan sesuai kolom urutan lalu id (bukan urutan pemilihan admin),
 * maksimal MENU_PILIHAN_MAX. Semua menu pilihan berlabel sama, sehingga FE mengambil judul dari label menu pertama.
 * Kategori yang dinonaktifkan admin (card 14.2.1) hanya menyembunyikan menunya dari beranda; menu tampil lagi
 * saat kategori diaktifkan. Belum ada menu pilihan tersimpan -> daftar kosong (bukan error).
 * Card 4.4: respons memuat id menu dan id kategori (category_id); field lain tidak berubah.
 */
function kirim_menu_pilihan(): void
{
    simulate_error('Menu pilihan gagal dimuat', 'MNU-5001');

    $label = $_GET['label'] ?? '';
    if (!is_string($label)) {
        $label = '__tidak_valid__';   // ?label[]=x dan sejenisnya: ditolak oleh validasi di bawah
    }

    $sql = 'SELECT m.id, m.category_id, m.label, m.foto, m.nama, m.harga
              FROM menu_pilihan p
              JOIN menu m ON m.id = p.menu_id
              JOIN menu_category c ON c.id = m.category_id AND c.status = \'aktif\'
             WHERE m.status = \'aktif\'
               AND m.label IS NOT NULL';
    $params = [];

    if ($label !== '') {
        $sql .= ' AND m.label = :label';
        $params[':label'] = $label;
    }

    $sql .= ' ORDER BY m.urutan, m.id LIMIT ' . MENU_PILIHAN_MAX;

    try {
        // Nilai label yang sah dibaca dari enum kolom menu.label (bukan daftar tetap di kode),
        // sehingga label baru yang ditambahkan di database tidak ditolak di sini.
        if ($label !== '') {
            $labelSah = daftar_enum_label(db());
            if (!in_array($label, $labelSah, true)) {
                $terakhir = array_pop($labelSah);
                $daftar   = $labelSah ? implode(', ', $labelSah) . ', atau ' . $terakhir : $terakhir;
                respond(400, false, 'Label tidak valid. Gunakan ' . $daftar, null, 'MNU-4001');
            }
        }

        $stmt = db()->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();

        $data = array_map(static function (array $r): array {
            return [
                'id'          => (int) $r['id'],
                'category_id' => (int) $r['category_id'],   // card 4.4: id kategori menu
                'label'       => $r['label'],               // best_seller | signature | new
                'foto'        => $r['foto'],                // path relatif (kolom gambar), contoh: uploads/menu/nama-file.png
                'nama'        => $r['nama'],
                'harga'       => (int) $r['harga'],
            ];
        }, $rows);

        // Belum ada menu berlabel: bukan error, FE yang memutuskan tampilannya
        if (!$data) {
            respond(200, true, 'Belum ada menu pilihan', []);
        }

        respond(200, true, 'Menu pilihan berhasil diambil', $data);

    } catch (Throwable $e) {
        error_log('[menu.php] ' . $e->getMessage());
        app_log_exception($e);
        respond(500, false, 'Menu pilihan gagal dimuat', null, 'MNU-5002');
    }
}

/**
 * Card 9.1.1 - Daftar menu berdasarkan kategori (halaman Menu).
 * GET /api/menu.php?category_id={id}
 * Menu berstatus aktif pada kategori aktif tersebut, diurutkan sesuai kolom urutan.
 * Berbeda dengan menu pilihan, kolom label boleh kosong (null).
 */
function kirim_menu_per_kategori(): void
{
    simulate_error('Daftar menu gagal dimuat', 'MNU-5003');

    $id = $_GET['category_id'];
    if (!is_string($id) || !ctype_digit($id) || (int) $id < 1) {
        respond(400, false, 'Parameter category_id tidak valid', null, 'MNU-4003');
    }

    try {
        $stmt = db()->prepare(
            'SELECT id
               FROM menu_category
              WHERE id = :id AND status = \'aktif\'
              LIMIT 1'
        );
        $stmt->execute([':id' => (int) $id]);

        if (!$stmt->fetch()) {
            respond(404, false, 'Kategori menu tidak ditemukan', null, 'MNU-4041');
        }

        $stmt = db()->prepare(
            'SELECT id, label, foto, nama, harga
               FROM menu
              WHERE category_id = :id
                AND status = \'aktif\'
              ORDER BY urutan, id'
        );
        $stmt->execute([':id' => (int) $id]);

        $data = array_map(static function (array $r): array {
            return [
                'id'    => (int) $r['id'],
                'label' => $r['label'],   // best_seller | signature | new | null
                'foto'  => $r['foto'],    // path relatif, contoh: uploads/menu/nama-file.png
                'nama'  => $r['nama'],
                'harga' => (int) $r['harga'],
            ];
        }, $stmt->fetchAll());

        // Kategori valid tetapi belum punya menu: bukan error, FE yang memutuskan tampilannya
        if (!$data) {
            respond(200, true, 'Belum ada menu pada kategori ini', []);
        }

        respond(200, true, 'Daftar menu berhasil diambil', $data);

    } catch (PDOException $e) {
        error_log('[menu.php] ' . $e->getMessage());
        app_log_exception($e);
        respond(500, false, 'Daftar menu gagal dimuat', null, 'MNU-5004');
    }
}

/**
 * Card 9.2.1 - Detail menu berdasarkan ID menu (pop-up detail menu).
 * GET /api/menu.php?id={id}
 * Hanya menu berstatus aktif pada kategori aktif (sama dengan syarat daftar menu di card 9.1.1),
 * sehingga menu yang tidak tampil di daftar juga tidak bisa dibuka detailnya.
 * Kolom deskripsi dan foto boleh kosong (null), FE yang memutuskan tampilannya.
 */
function kirim_detail_menu(): void
{
    simulate_error('Detail menu gagal dimuat', 'MNU-5005');

    $id = $_GET['id'];
    if (!is_string($id) || !ctype_digit($id) || (int) $id < 1) {
        respond(400, false, 'Parameter id tidak valid', null, 'MNU-4004');
    }

    try {
        $stmt = db()->prepare(
            'SELECT m.id, m.label, m.foto, m.nama, m.harga, m.deskripsi
               FROM menu m
               JOIN menu_category c ON c.id = m.category_id AND c.status = \'aktif\'
              WHERE m.id = :id
                AND m.status = \'aktif\'
              LIMIT 1'
        );
        $stmt->execute([':id' => (int) $id]);
        $r = $stmt->fetch();

        if (!$r) {
            respond(404, false, 'Menu tidak ditemukan', null, 'MNU-4042');
        }

        respond(200, true, 'Detail menu berhasil diambil', [
            'id'        => (int) $r['id'],
            'label'     => $r['label'],      // best_seller | signature | new | null
            'foto'      => $r['foto'],       // path relatif, contoh: uploads/menu/nama-file.png (boleh null)
            'nama'      => $r['nama'],
            'harga'     => (int) $r['harga'],
            'deskripsi' => $r['deskripsi'],  // teks deskripsi menu (boleh null)
        ]);

    } catch (PDOException $e) {
        error_log('[menu.php] ' . $e->getMessage());
        app_log_exception($e);
        respond(500, false, 'Detail menu gagal dimuat', null, 'MNU-5006');
    }
}

only_get();

if (($_GET['featured'] ?? '') === '1') {
    kirim_menu_pilihan();
}

if (isset($_GET['category_id'])) {
    kirim_menu_per_kategori();
}

if (isset($_GET['id'])) {
    kirim_detail_menu();
}

// Mode lain belum tersedia
respond(400, false, 'Parameter tidak dikenali. Gunakan ?featured=1, ?category_id={id}, atau ?id={id}', null, 'MNU-4002');