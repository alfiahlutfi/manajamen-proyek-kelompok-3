<?php
// backend/config/app_log.php
// Application Error Logging: mencatat exception, gagal koneksi DB, fatal error, dan respons 5xx
// ke tabel `app_error_log` (terpisah dari security_event_log).
//
// Prinsip:
//  1. Tidak pernah mengubah isi respons API. Pengunjung hanya melihat pesan umum + error_code.
//  2. Penulisan log dilakukan SETELAH respons terkirim (shutdown + fastcgi_finish_request bila ada),
//     dan semua dibungkus try/catch -> kegagalan log tidak bisa menggagalkan request.
//  3. Pesan disanitasi: nilai data, host/nama DB, dan path server dibuang. Stack trace TIDAK disimpan.
//  4. Bila DB sendiri yang mati, tidak mungkin menulis ke DB -> hanya error_log() PHP (lihat panduan).

require_once __DIR__ . '/security_log.php'; // memakai helper bersama (koneksi, request ID, pembersih teks)

const APP_LOG_RETENTION_DAYS = 60;   // log lebih tua dihapus otomatis (pembersihan oportunistik, tanpa cron)
const APP_LOG_PURGE_CHANCE   = 50;   // ~1 dari 50 penulisan memicu pembersihan
const APP_LOG_DEDUPE_SECONDS = 60;   // error identik (kode+endpoint+pesan) dalam jendela ini dicatat sekali
const APP_LOG_HOURLY_CAP     = 500;  // batas baris per jam (cegah tabel dibanjiri)

/** Keadaan request ini (di memori saja; tidak menyentuh DB sampai shutdown). */
final class AppLogState
{
    public static ?Throwable $exception = null;
    public static ?int $status = null;
    public static ?string $errorCode = null;
    public static bool $registered = false;
}

/** Dipanggil dari blok catch: simpan exception terakhir di memori. Murah dan tidak pernah melempar. */
function app_log_exception(Throwable $e): void
{
    AppLogState::$exception = $e;
}

/** Dipanggil respond() untuk status >= 500: ingat status/kode dan kirim X-Request-Id (hanya header). */
function app_log_response(int $status, ?string $errorCode): void
{
    AppLogState::$status    = $status;
    AppLogState::$errorCode = $errorCode;
    try {
        if (!headers_sent()) {
            header('X-Request-Id: ' . security_log_request_id());
        }
    } catch (Throwable $e) {
        // abaikan: header ini hanya bantuan penelusuran
    }
}

/** Pasang handler global satu kali: exception tak tertangkap -> JSON 500 yang aman + log. */
function app_log_register(): void
{
    if (AppLogState::$registered) {
        return;
    }
    AppLogState::$registered = true;

    // Produksi: jangan pernah tampilkan error PHP ke pengunjung (dicatat saja).
    if (!APP_DEBUG) {
        @ini_set('display_errors', '0');
        @ini_set('display_startup_errors', '0');
    }
    @ini_set('log_errors', '1');

    set_exception_handler('app_log_exception_handler');
    register_shutdown_function('app_log_shutdown');
}

function app_log_is_connection_failure(Throwable $e): bool
{
    // Kegagalan MENYAMBUNG ke DB (server mati, kredensial salah, database tidak ada): PDOException tanpa
    // errorInfo, atau pesan berkode koneksi MySQL/MariaDB. Kueri yang gagal punya errorInfo dan tidak cocok.
    if (!($e instanceof PDOException)) {
        return false;
    }
    if (empty($e->errorInfo)) {
        return true;
    }
    return preg_match('/\[(2002|2003|2006|2013|1044|1045|1049)\]/', $e->getMessage()) === 1;
}

/** Exception yang lolos dari semua try/catch (termasuk gagal koneksi saat memuat database.php). */
function app_log_exception_handler(Throwable $e): void
{
    AppLogState::$exception = $e;
    $code = app_log_is_connection_failure($e) ? 'SYS-5001' : 'SYS-5000';
    // Pesan generik: tidak ada detail internal. Format sama dengan respons error lain.
    respond(500, false, 'Terjadi kesalahan pada server', null, $code);
}

function app_log_shutdown(): void
{
    try {
        $last    = error_get_last();
        $isFatal = is_array($last) && in_array($last['type'], [E_ERROR, E_PARSE, E_CORE_ERROR, E_COMPILE_ERROR], true);

        if (AppLogState::$exception === null && AppLogState::$status === null && !$isFatal) {
            return; // request normal, tidak ada yang dicatat
        }
        // Lepaskan klien lebih dulu bila memungkinkan; penulisan log tidak boleh memperlambat respons.
        if (function_exists('fastcgi_finish_request')) {
            @fastcgi_finish_request();
        }
        app_log_flush($isFatal ? $last : null);
    } catch (Throwable $e) {
        // tidak ada yang boleh keluar dari shutdown function
    }
}

/** Menyusun satu baris dari keadaan request lalu menuliskannya. Dipisah agar bisa diuji. */
function app_log_flush(?array $fatal = null): void
{
    $e      = AppLogState::$exception;
    $status = AppLogState::$status ?? ($fatal !== null ? 500 : (int) http_response_code());

    if ($e !== null) {
        $class = get_class($e);
        $code  = (string) $e->getCode();
        if ($e instanceof PDOException && is_array($e->errorInfo) && isset($e->errorInfo[1])) {
            $code = $e->getCode() . '/' . $e->errorInfo[1];   // SQLSTATE/kode driver
        }
        $row = ['class' => $class, 'ecode' => $code, 'message' => $e->getMessage(), 'file' => $e->getFile(), 'line' => $e->getLine()];
    } elseif ($fatal !== null) {
        $row = ['class' => 'FatalError', 'ecode' => (string) $fatal['type'], 'message' => (string) $fatal['message'],
                'file' => (string) $fatal['file'], 'line' => (int) $fatal['line']];
    } else {
        $row = ['class' => null, 'ecode' => null, 'message' => null, 'file' => null, 'line' => null];
    }

    $row['severity']   = $fatal !== null ? 'fatal' : ($status >= 500 ? 'error' : 'warning');
    $row['error_code'] = AppLogState::$errorCode ?? ($fatal !== null ? 'SYS-5002' : null);
    $row['status']     = $status;
    $row['db_down']    = $e !== null && app_log_is_connection_failure($e);

    app_log_write($row);
}

/** Buang bagian yang bisa berisi data/rahasia dari pesan error. */
function app_log_redact(?string $message): ?string
{
    if ($message === null || $message === '') {
        return null;
    }
    $m = preg_replace("/'[^']*'/", "'?'", $message);          // nilai & nama di dalam kutip tunggal
    $m = preg_replace('/"[^"]*"/', '"?"', (string) $m);
    foreach (['DB_HOST', 'DB_NAME', 'DB_USER'] as $const) {   // identitas database (bukan password)
        if (defined($const) && constant($const) !== '') {
            $m = str_ireplace((string) constant($const), '[db]', (string) $m);
        }
    }
    $m = preg_replace('#(?:[A-Za-z]:)?[\\\\/][\w .\\\\/\-]+\.php#', '[path]', (string) $m); // path file server
    $m = preg_replace('/\s+/', ' ', (string) $m);
    return security_log_clean(trim((string) $m), 255);
}

function app_log_relative_file(?string $file): ?string
{
    if ($file === null || $file === '') {
        return null;
    }
    $root = str_replace('\\', '/', dirname(__DIR__)) . '/';  // folder backend/
    $f    = str_replace('\\', '/', $file);
    if (strpos($f, $root) === 0) {
        $f = substr($f, strlen($root));
    } else {
        $f = basename($f);                                    // di luar backend/: hanya nama file
    }
    return security_log_clean($f, 120);
}

/** Tulis ke tabel. Tidak pernah melempar; bila gagal, jatuh ke error_log() PHP. */
function app_log_write(array $r): void
{
    $message  = app_log_redact($r['message'] ?? null);
    $endpoint = security_log_endpoint();
    $method   = security_log_clean((string) ($_SERVER['REQUEST_METHOD'] ?? ''), 10);
    $fallback = '[APPLOG] ' . ($r['error_code'] ?? '-') . ' ' . ($r['class'] ?? '-') . ': ' . ($message ?? '-')
              . ' rid=' . security_log_request_id();

    try {
        if (!empty($r['db_down'])) {            // DB mati: menulis ke DB pasti gagal dan lambat
            error_log($fallback);
            return;
        }
        $pdo = security_log_pdo();

        $cnt = $pdo->query("SELECT COUNT(*) FROM app_error_log WHERE created_at >= (NOW() - INTERVAL 1 HOUR)");
        if ($cnt && (int) $cnt->fetchColumn() >= APP_LOG_HOURLY_CAP) {
            return;
        }

        $stmt = $pdo->prepare(
            'SELECT 1 FROM app_error_log
              WHERE error_code <=> :c AND endpoint <=> :ep AND message <=> :m
                AND created_at >= (NOW() - INTERVAL ' . (int) APP_LOG_DEDUPE_SECONDS . ' SECOND) LIMIT 1'
        );
        $stmt->execute([':c' => $r['error_code'] ?? null, ':ep' => $endpoint !== '' ? $endpoint : null, ':m' => $message]);
        if ($stmt->fetchColumn() !== false) {
            return; // error identik baru saja tercatat
        }

        $stmt = $pdo->prepare(
            'INSERT INTO app_error_log
               (severity, error_code, exception_class, exception_code, message, file, line,
                http_method, endpoint, http_status, request_id)
             VALUES (:sev, :code, :class, :ecode, :msg, :file, :line, :method, :ep, :status, :rid)'
        );
        $stmt->execute([
            ':sev'    => $r['severity'] ?? 'error',
            ':code'   => $r['error_code'] ?? null,
            ':class'  => isset($r['class']) ? security_log_clean((string) $r['class'], 80) : null,
            ':ecode'  => isset($r['ecode']) ? security_log_clean((string) $r['ecode'], 20) : null,
            ':msg'    => $message,
            ':file'   => app_log_relative_file($r['file'] ?? null),
            ':line'   => isset($r['line']) ? (int) $r['line'] : null,
            ':method' => $method !== '' ? $method : null,
            ':ep'     => $endpoint !== '' ? $endpoint : null,
            ':status' => $r['status'] ?? null,
            ':rid'    => security_log_request_id(),
        ]);

        if (random_int(1, APP_LOG_PURGE_CHANCE) === 1) {
            $pdo->exec('DELETE FROM app_error_log WHERE created_at < (NOW() - INTERVAL ' . (int) APP_LOG_RETENTION_DAYS . ' DAY) LIMIT 500');
        }
    } catch (Throwable $e) {
        error_log($fallback . ' (log DB gagal: ' . get_class($e) . ')');
    }
}
