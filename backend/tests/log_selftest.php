<?php
// backend/tests/log_selftest.php
// Uji mandiri security log + application error log terhadap DATABASE UJI.
// Jalankan dari terminal (CI atau Laragon):  php backend/tests/log_selftest.php
// Prasyarat: migrasi 001 dan 002 sudah diimpor ke database uji.
// JANGAN dijalankan pada database produksi (skrip menolak host InfinityFree).
//
// Tidak boleh di-upload ke hosting (folder tests/ tidak termasuk daftar unggah).

if (PHP_SAPI !== 'cli') {
    http_response_code(403);
    exit;
}

$_SERVER['REQUEST_METHOD']  = 'POST';
$_SERVER['REQUEST_URI']     = '/backend/api/admin/login.php?token=RAHASIA';
$_SERVER['REMOTE_ADDR']     = '203.0.113.7';           // IP dokumentasi (RFC 5737), khusus uji
$_SERVER['HTTP_USER_AGENT'] = 'LogSelfTest/1.0';
$_SERVER['HTTP_HOST']       = 'localhost';

require_once __DIR__ . '/../config/response.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../config/security_log.php';
require_once __DIR__ . '/../config/app_log.php';

if (stripos(DB_HOST, 'infinityfree') !== false) {
    fwrite(STDERR, "DITOLAK: ini database produksi.\n");
    exit(2);
}

$failures = 0;
function check(string $name, bool $ok): void
{
    global $failures;
    echo ($ok ? '  PASS  ' : '  FAIL  ') . $name . PHP_EOL;
    if (!$ok) {
        $failures++;
    }
}
function one(PDO $pdo, string $sql, array $p = []): mixed
{
    $s = $pdo->prepare($sql);
    $s->execute($p);
    return $s->fetchColumn();
}
function app_state_reset(): void
{
    AppLogState::$exception = null;
    AppLogState::$status    = null;
    AppLogState::$errorCode = null;
}

$pdo = db();
$IP  = '203.0.113.7';
$pdo->exec("DELETE FROM security_event_log WHERE ip_address = '$IP'");
$pdo->exec("DELETE FROM app_error_log WHERE endpoint = '/backend/api/admin/login.php'");

echo "== Security event log ==" . PHP_EOL;

check('login_success tercatat', security_log('login_success', 'info', 200, ['admin_id' => 1]) === true);
$row = $pdo->query("SELECT * FROM security_event_log WHERE ip_address = '$IP' AND event_type = 'login_success'")->fetch(PDO::FETCH_ASSOC);
check('endpoint tanpa query string (token tidak ikut)', $row && $row['endpoint'] === '/backend/api/admin/login.php');
check('request_id 12 karakter hex', $row && preg_match('/^[0-9a-f]{12}$/', (string) $row['request_id']) === 1);
check('admin_id, method, user_agent terisi', $row && (int) $row['admin_id'] === 1 && $row['http_method'] === 'POST' && $row['user_agent'] === 'LogSelfTest/1.0');

check('dedupe: kejadian pertama ditulis', security_log('admin_unauthenticated', 'warning', 401, ['dedupe_seconds' => 60]) === true);
check('dedupe: kejadian identik dilewati', security_log('admin_unauthenticated', 'warning', 401, ['dedupe_seconds' => 60]) === false);

for ($i = 0; $i < 6; $i++) {
    security_log_login_failed(null, 'PasswordSalahKetik123!', 'unknown_user');
}
check('6x login gagal -> 6 baris login_failed',
    (int) one($pdo, "SELECT COUNT(*) FROM security_event_log WHERE ip_address = ? AND event_type = 'login_failed'", [$IP]) === 6);
check('percobaan berulang -> tepat 1 login_repeated_failure',
    (int) one($pdo, "SELECT COUNT(*) FROM security_event_log WHERE ip_address = ? AND event_type = 'login_repeated_failure'", [$IP]) === 1);
$hash = (string) one($pdo, "SELECT identifier_hash FROM security_event_log WHERE ip_address = ? AND event_type = 'login_failed' LIMIT 1", [$IP]);
check('username tak dikenal disimpan sebagai hash 16 hex', preg_match('/^[0-9a-f]{16}$/', $hash) === 1);

for ($i = 1; $i <= 9; $i++) {
    $_SERVER['REQUEST_URI'] = '/backend/api/admin/endpoint' . $i;
    security_log_unauthenticated('no_session_cookie');
}
check('akses tanpa sesi berulang -> tepat 1 admin_probe_suspected',
    (int) one($pdo, "SELECT COUNT(*) FROM security_event_log WHERE ip_address = ? AND event_type = 'admin_probe_suspected'", [$IP]) === 1);
$_SERVER['REQUEST_URI'] = '/backend/api/admin/login.php?token=RAHASIA';

security_log_foreign_origin('https://situs-asing.example');
security_log_foreign_origin('http://localhost:5500'); // sama dengan HTTP_HOST -> bukan asing
check('Origin asing tercatat, Origin situs sendiri tidak',
    (int) one($pdo, "SELECT COUNT(*) FROM security_event_log WHERE ip_address = ? AND event_type = 'admin_foreign_origin'", [$IP]) === 1);

$pdo->exec('RENAME TABLE security_event_log TO security_event_log_tmp');
try {
    $threw = false;
    try {
        $r = security_log('login_success', 'info', 200, ['admin_id' => 1]);
        $r2 = security_log_unauthenticated('x');
        security_log_login_failed(null, 'x', 'unknown_user');
    } catch (Throwable $e) {
        $threw = true;
    }
    check('tabel hilang: logger tidak melempar error dan mengembalikan false', !$threw && $r === false);
} finally {
    $pdo->exec('RENAME TABLE security_event_log_tmp TO security_event_log');
}

$dump = (string) one($pdo, "SELECT GROUP_CONCAT(CONCAT_WS('|', event_type, severity, identifier_hash, endpoint, user_agent, detail) SEPARATOR '#') FROM security_event_log WHERE ip_address = ?", [$IP]);
check('log keamanan tidak berisi data sensitif (token, password yang diketik, PHPSESSID, hash bcrypt)',
    stripos($dump, 'RAHASIA') === false && strpos($dump, 'PasswordSalahKetik') === false
    && stripos($dump, 'PHPSESSID') === false && strpos($dump, '$2y$') === false);

echo "== Application error log ==" . PHP_EOL;

app_state_reset();
try {
    $pdo->query("SELECT * FROM tabel_tidak_ada_xyz WHERE kolom = 'NilaiRahasia99'");
} catch (PDOException $e) {
    app_log_exception($e);
    AppLogState::$status    = 500;
    AppLogState::$errorCode = 'ARE-5002';
}
app_log_flush();
$e = $pdo->query("SELECT * FROM app_error_log WHERE endpoint = '/backend/api/admin/login.php' AND error_code = 'ARE-5002' ORDER BY id DESC LIMIT 1")->fetch(PDO::FETCH_ASSOC);
check('exception PDO tercatat (severity error, status 500)', $e && $e['severity'] === 'error' && (int) $e['http_status'] === 500);
check('kelas exception dan kode SQLSTATE/driver tersimpan', $e && $e['exception_class'] === 'PDOException' && strpos((string) $e['exception_code'], '/') !== false);
check('pesan disanitasi (nilai data & nama tabel di dalam kutip dibuang)',
    $e && strpos((string) $e['message'], 'NilaiRahasia99') === false && strpos((string) $e['message'], 'tabel_tidak_ada_xyz') === false);
check('file relatif ke backend/ dan nomor baris terisi', $e && $e['file'] === 'tests/log_selftest.php' && (int) $e['line'] > 0);
check('request_id sama dengan request_id security log', $e && $e['request_id'] === security_log_request_id());

app_log_flush(); // error identik < 60 detik
check('dedupe: error identik tidak ditulis dua kali',
    (int) one($pdo, "SELECT COUNT(*) FROM app_error_log WHERE endpoint = '/backend/api/admin/login.php' AND error_code = 'ARE-5002'") === 1);

app_state_reset();
$redacted = (string) app_log_redact("Access denied for user 'root'@'localhost' (using password: YES) in C:\\xampp\\htdocs\\a\\x.php");
check('redaksi: user/host dalam kutip dan path server dibuang',
    strpos($redacted, 'root') === false && stripos($redacted, 'xampp') === false);

app_state_reset();
$conn = null;
try {
    new PDO('mysql:host=127.0.0.1;port=1;dbname=x', 'u', 'p');
} catch (PDOException $ce) {
    $conn = $ce;
}
check('gagal koneksi DB dikenali sebagai connection failure', $conn !== null && app_log_is_connection_failure($conn));
$before = (int) one($pdo, 'SELECT COUNT(*) FROM app_error_log');
AppLogState::$exception = $conn;
AppLogState::$status    = 500;
AppLogState::$errorCode = 'SYS-5001';
app_log_flush();
check('DB mati: tidak mencoba menulis ke DB (hanya error_log), tidak melempar',
    (int) one($pdo, 'SELECT COUNT(*) FROM app_error_log') === $before);
app_state_reset();

$pdo->exec('RENAME TABLE app_error_log TO app_error_log_tmp');
try {
    $threw = false;
    try {
        AppLogState::$status    = 500;
        AppLogState::$errorCode = 'XXX-5000';
        app_log_flush();
    } catch (Throwable $e2) {
        $threw = true;
    }
    check('tabel app_error_log hilang: pencatat tidak melempar error', !$threw);
} finally {
    $pdo->exec('RENAME TABLE app_error_log_tmp TO app_error_log');
    app_state_reset();
}

$pdo->exec("DELETE FROM security_event_log WHERE ip_address = '$IP'");
$pdo->exec("DELETE FROM app_error_log WHERE endpoint = '/backend/api/admin/login.php'");

echo PHP_EOL . ($failures === 0 ? 'SEMUA UJI LULUS' : "$failures UJI GAGAL") . PHP_EOL;
exit($failures === 0 ? 0 : 1);
