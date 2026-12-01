<?php
// backend/tests/postman/make_fixtures.php
// Membuat 12 foto uji yang dipakai koleksi Postman (request upload foto menu).
// Dijalankan di CI sebelum Newman:  php make_fixtures.php fixtures
// Bisa juga dijalankan lokal      :  php make_fixtures.php fixtures   (lalu pilih folder itu di Postman)
//
// Ukuran objek sengaja dibuat persis sama dengan angka yang dicek di test Postman
// (mis. TC3 14.5.1 mengharapkan objek hasil pangkas 400x900, TC6 mengharapkan 720x1200).

$dir = $argv[1] ?? 'fixtures';
if (!is_dir($dir)) {
    mkdir($dir, 0777, true);
}

/** Kanvas RGBA transparan penuh. */
function kanvas(int $w, int $h)
{
    $im = imagecreatetruecolor($w, $h);
    imagealphablending($im, false);
    imagesavealpha($im, true);
    imagefill($im, 0, 0, imagecolorallocatealpha($im, 0, 0, 0, 127));
    return $im;
}

/** Gambar "objek" (persegi panjang berwarna) dengan opasitas tertentu (0-100). */
function objek($im, int $x, int $y, int $w, int $h, int $opasitas = 100, array $rgb = [150, 90, 40]): void
{
    $alphaGd = (int) round(127 * (100 - $opasitas) / 100);
    $c = imagecolorallocatealpha($im, $rgb[0], $rgb[1], $rgb[2], $alphaGd);
    imagefilledrectangle($im, $x, $y, $x + $w - 1, $y + $h - 1, $c);
}

function simpan_png($im, string $path): void
{
    imagepng($im, $path, 9);
    imagedestroy($im);
    echo "dibuat: $path (" . filesize($path) . " byte)\n";
}

// 1. PNG valid, transparan, objek 300x500 dengan sedikit margin
$im = kanvas(360, 560);
objek($im, 30, 30, 300, 500);
simpan_png($im, "$dir/foto_png_valid.png");

// 2. Margin lebar: objek 400x900 di tengah kanvas besar -> setelah dipangkas 400x900 lalu dikecilkan
$im = kanvas(1200, 1600);
objek($im, 400, 350, 400, 900);
simpan_png($im, "$dir/foto_margin_lebar.png");

// 3. Gelas tembus pandang: objek 400x604, opasitas ~30% (semi-transparan tetap dihitung objek)
$im = kanvas(520, 720);
objek($im, 60, 60, 400, 604, 30, [180, 220, 235]);
simpan_png($im, "$dir/foto_gelas_tembus_pandang.png");

// 4. Foto kecil: objek 100x170 (tidak boleh diperbesar)
$im = kanvas(160, 230);
objek($im, 30, 30, 100, 170);
simpan_png($im, "$dir/foto_kecil.png");

// 5. Foto besar: objek 720x1200 (dikecilkan, perbandingan 720:1200)
$im = kanvas(900, 1400);
objek($im, 90, 100, 720, 1200);
simpan_png($im, "$dir/foto_besar.png");

// 6. PNG tanpa alpha channel (RGB biasa) -> ditolak MNU-4014
$im = imagecreatetruecolor(300, 400);
imagefill($im, 0, 0, imagecolorallocate($im, 200, 120, 60));
simpan_png($im, "$dir/foto_rgb_tanpa_alpha.png");

// 7. RGBA tetapi seluruh piksel buram -> ditolak MNU-4014
$im = kanvas(300, 400);
objek($im, 0, 0, 300, 400);
simpan_png($im, "$dir/foto_rgba_buram.png");

// 8. Transparan seluruhnya, tidak ada objek -> ditolak MNU-4015
simpan_png(kanvas(300, 400), "$dir/foto_transparan_kosong.png");

// 9. Foto rusak/terpotong: PNG valid lalu dipotong separuh
$im = kanvas(360, 560);
objek($im, 30, 30, 300, 500);
$tmp = "$dir/_tmp.png";
imagepng($im, $tmp, 0);
imagedestroy($im);
$data = file_get_contents($tmp);
file_put_contents("$dir/foto_rusak.png", substr($data, 0, (int) (strlen($data) / 2)));
unlink($tmp);
echo "dibuat: $dir/foto_rusak.png\n";

// 10. Dimensi terlalu besar: sisi 6100 px (> batas 6000), tipis sehingga berkas kecil
$im = kanvas(6100, 120);
objek($im, 100, 20, 5000, 80);
simpan_png($im, "$dir/foto_dimensi_besar.png");

// 11. Bukan PNG: JPEG yang diberi nama .png -> ditolak MNU-4006
$im = imagecreatetruecolor(300, 400);
imagefill($im, 0, 0, imagecolorallocate($im, 90, 160, 90));
imagejpeg($im, "$dir/foto_bukan_png.png", 90);
imagedestroy($im);
echo "dibuat: $dir/foto_bukan_png.png\n";

// 12. Lebih dari 2 MB: PNG berisi derau acak (tidak bisa dikompres)
mt_srand(42);
$w = 900; $h = 900;
$im = imagecreatetruecolor($w, $h);
for ($y = 0; $y < $h; $y++) {
    for ($x = 0; $x < $w; $x++) {
        imagesetpixel($im, $x, $y, imagecolorallocate($im, mt_rand(0, 255), mt_rand(0, 255), mt_rand(0, 255)));
    }
}
imagepng($im, "$dir/foto_lebih_2mb.png", 1);
imagedestroy($im);
$ukuran = filesize("$dir/foto_lebih_2mb.png");
echo "dibuat: $dir/foto_lebih_2mb.png ($ukuran byte)\n";
if ($ukuran <= 2 * 1024 * 1024) {
    fwrite(STDERR, "GAGAL: foto_lebih_2mb.png harus lebih dari 2 MB\n");
    exit(1);
}
