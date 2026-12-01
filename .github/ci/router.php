<?php
// Router untuk `php -S` (server bawaan PHP) khusus CI.
// Server bawaan PHP tidak membaca .htaccess, jadi aturan rewrite di
// backend/api/.htaccess ditiru di sini:
//   kalau request BUKAN file/folder yang ada, TAPI "<path>.php" ada -> jalankan file itu.
// Contoh: /api/cafe -> backend/api/cafe.php

$docroot = $_SERVER['DOCUMENT_ROOT'];
$path    = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$path    = rawurldecode($path);
$full    = $docroot . $path;

// File/folder yang benar-benar ada (mis. gambar di /uploads/...) -> biarkan server bawaan yang layani.
if ($path !== '/' && file_exists($full) && !is_dir($full)) {
    // Meniru uploads/.htaccess: skrip PHP di folder uploads tidak boleh dijalankan.
    if (str_starts_with($path, '/uploads/') && preg_match('/\.(php|phtml|phar|php[0-9])$/i', $path)) {
        http_response_code(403);
        exit;
    }
    return false;
}

// Rewrite ke <path>.php (hanya untuk /api/...)
if (str_starts_with($path, '/api/') && is_file($full . '.php')) {
    $_SERVER['SCRIPT_NAME']     = $path . '.php';
    $_SERVER['PHP_SELF']        = $path . '.php';
    $_SERVER['SCRIPT_FILENAME'] = $full . '.php';
    chdir(dirname($full));
    require $full . '.php';
    return true;
}

http_response_code(404);
header('Content-Type: text/plain; charset=utf-8');
echo "404 Not Found";
