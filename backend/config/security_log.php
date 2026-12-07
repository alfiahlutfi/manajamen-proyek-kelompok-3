<?php
// backend/config/security_log.php
// Pencatatan kejadian keamanan ke tabel `security_event_log`.
//
// Aturan emas file ini: MENCATAT TIDAK BOLEH MERUSAK REQUEST.
// Semua fungsi membungkus kerjanya dengan try/catch dan tidak pernah melempar error.
// Bila tabel belum dibuat / DB bermasalah, log dilewati dan request tetap berjalan normal.
//
// TIDAK PERNAH dicatat: password, hash password, cookie, session ID, token, isi body request.
// Username yang tidak dikenal hanya disimpan sebagai potongan hash (tidak bisa dibaca balik),
// karena orang kadang salah mengetik password di kolom username.

// --- Pengaturan (ubah di sini bila perlu) ---
const SECURITY_LOG_RETENTION_DAYS    = 90;   // log lebih tua dari ini dihapus otomatis
const SECURITY_LOG_PURGE_CHANCE      = 50;   // ~1 dari 50 penulisan memicu pembersihan (cron tidak tersedia)
const SECURITY_LOG_BRUTE_THRESHOLD   = 5;    // login gagal per IP dalam jendela -> peringatan "login_repeated_failure"
const SECURITY_LOG_BRUTE_WINDOW_MIN  = 15;
const SECURITY_LOG_FLOOD_CAP         = 100;  // batas baris login_failed per IP per jendela (cegah tabel dibanjiri)
const SECURITY_LOG_PROBE_THRESHOLD   = 8;    // akses admin tanpa sesi per IP dalam jendela -> "admin_probe_suspected"
const SECURITY_LOG_PROBE_WINDOW_MIN  = 10;
// Sumber IP. Biarkan '' (memakai REMOTE_ADDR, tidak bisa dipalsukan klien).
// Isi mis. 'HTTP_X_FORWARDED_FOR' HANYA jika terbukti semua log memakai IP proxy yang sama
// dan Anda yakin header itu dipasang oleh hosting (bukan bisa diisi sembarang orang).
const SECURITY_LOG_TRUSTED_IP_HEADER = '';

/** Koneksi DB. Memakai db() bila sudah ada; bila belum, memuat database.php (endpoint logout/session). */
function security_log_pdo(): PDO
{
    if (!function_exists('db')) {
        require_once __DIR__ . '/database.php';
    }
    return db();
}

/** Satu ID per request, untuk mengaitkan beberapa baris log dari request yang sama. */
function security_log_request_id(): string
{
    static $id = null;
    if ($id === null) {
        $id = bin2hex(random_bytes(6)); // 12 karakter hex
    }
    return $id;
}

function security_log_client_ip(): ?string
{
    $ip = (string) ($_SERVER['REMOTE_ADDR'] ?? '');
    if (SECURITY_LOG_TRUSTED_IP_HEADER !== '') {
        $first = trim(explode(',', (string) ($_SERVER[SECURITY_LOG_TRUSTED_IP_HEADER] ?? ''))[0]);
        if ($first !== '') {
            $ip = $first;
        }
    }
    return filter_var($ip, FILTER_VALIDATE_IP) !== false ? $ip : null;
}

/** Hanya karakter ASCII yang bisa dicetak, dipotong; aman dimasukkan ke kolom utf8mb4. */
function security_log_clean(string $text, int $max): string
{
    return substr(preg_replace('/[^\x20-\x7E]/', '?', $text), 0, $max);
}

function security_log_endpoint(): string
{
    $path = parse_url((string) ($_SERVER['REQUEST_URI'] ?? ''), PHP_URL_PATH);
    return security_log_clean(is_string($path) ? $path : '', 120);
}

function security_log_internal_error(Throwable $e): void
{
    static $reported = false;
    if (!$reported) {          // satu kali per request supaya error_log tidak penuh
        $reported = true;
        error_log('[SECLOG] gagal mencatat: ' . get_class($e));
    }
}

/** Hitung baris event_type dari IP yang sama dalam N menit terakhir. */
function security_log_count(PDO $pdo, string $type, ?string $ip, int $minutes): int
{
    $stmt = $pdo->prepare(
        'SELECT COUNT(*) FROM security_event_log
          WHERE event_type = :t AND ip_address <=> :ip
            AND created_at >= (NOW() - INTERVAL ' . (int) $minutes . ' MINUTE)'
    );
    $stmt->bindValue(':t', $type);
    $stmt->bindValue(':ip', $ip, $ip === null ? PDO::PARAM_NULL : PDO::PARAM_STR);
    $stmt->execute();
    return (int) $stmt->fetchColumn();
}

/**
 * Catat satu kejadian. Mengembalikan true bila baris benar-benar ditulis.
 *
 * $opt: admin_id (int), identifier (username yang dicoba -> disimpan sebagai potongan hash),
 *       detail (kode alasan singkat), dedupe_seconds (lewati bila kejadian sama sudah tercatat),
 *       dedupe_by_endpoint (bool, default true).
 */
function security_log(string $eventType, string $severity, ?int $httpStatus, array $opt = []): bool
{
    try {
        $pdo      = security_log_pdo();
        $ip       = security_log_client_ip();
        $endpoint = security_log_endpoint();

        $dedupe = (int) ($opt['dedupe_seconds'] ?? 0);
        if ($dedupe > 0) {
            $byEndpoint = (bool) ($opt['dedupe_by_endpoint'] ?? true);
            $sql = 'SELECT 1 FROM security_event_log
                     WHERE event_type = :t AND ip_address <=> :ip'
                 . ($byEndpoint ? ' AND endpoint <=> :ep' : '')
                 . ' AND created_at >= (NOW() - INTERVAL ' . $dedupe . ' SECOND) LIMIT 1';
            $stmt = $pdo->prepare($sql);
            $stmt->bindValue(':t', $eventType);
            $stmt->bindValue(':ip', $ip, $ip === null ? PDO::PARAM_NULL : PDO::PARAM_STR);
            if ($byEndpoint) {
                $stmt->bindValue(':ep', $endpoint);
            }
            $stmt->execute();
            if ($stmt->fetchColumn() !== false) {
                return false; // kejadian sama baru saja tercatat
            }
        }

        $identifierHash = null;
        if (isset($opt['identifier']) && is_string($opt['identifier']) && $opt['identifier'] !== '') {
            $identifierHash = substr(hash('sha256', 'acala-seclog|' . mb_strtolower(trim($opt['identifier']))), 0, 16);
        }

        $stmt = $pdo->prepare(
            'INSERT INTO security_event_log
               (event_type, severity, http_status, admin_id, identifier_hash, ip_address,
                http_method, endpoint, user_agent, request_id, detail)
             VALUES (:type, :sev, :status, :admin, :ident, :ip, :method, :ep, :ua, :rid, :detail)'
        );
        $stmt->execute([
            ':type'   => security_log_clean($eventType, 40),
            ':sev'    => security_log_clean($severity, 10),
            ':status' => $httpStatus,
            ':admin'  => isset($opt['admin_id']) ? (int) $opt['admin_id'] : null,
            ':ident'  => $identifierHash,
            ':ip'     => $ip,
            ':method' => security_log_clean((string) ($_SERVER['REQUEST_METHOD'] ?? ''), 10) ?: null,
            ':ep'     => $endpoint !== '' ? $endpoint : null,
            ':ua'     => security_log_clean((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 160) ?: null,
            ':rid'    => security_log_request_id(),
            ':detail' => isset($opt['detail']) ? security_log_clean((string) $opt['detail'], 120) : null,
        ]);

        // Retensi: tanpa cron, pembersihan dilakukan sesekali saat ada penulisan log.
        if (random_int(1, SECURITY_LOG_PURGE_CHANCE) === 1) {
            $pdo->exec(
                'DELETE FROM security_event_log
                  WHERE created_at < (NOW() - INTERVAL ' . (int) SECURITY_LOG_RETENTION_DAYS . ' DAY) LIMIT 500'
            );
        }
        return true;
    } catch (Throwable $e) {
        security_log_internal_error($e);
        return false;
    }
}

/**
 * Login gagal (username tidak ada atau password salah). Juga mendeteksi percobaan berulang
 * dari IP yang sama. Hanya MENCATAT; tidak memblokir login.
 */
function security_log_login_failed(?int $adminId, string $username, string $reason): void
{
    try {
        $ip     = security_log_client_ip();
        $recent = security_log_count(security_log_pdo(), 'login_failed', $ip, SECURITY_LOG_BRUTE_WINDOW_MIN);

        $written = false;
        if ($recent < SECURITY_LOG_FLOOD_CAP) {
            $written = security_log('login_failed', 'warning', 401, [
                'admin_id'   => $adminId,
                'identifier' => $adminId === null ? $username : null, // akun dikenal -> cukup admin_id
                'detail'     => $reason,
            ]);
        }

        if ($ip !== null && ($recent + ($written ? 1 : 0)) >= SECURITY_LOG_BRUTE_THRESHOLD) {
            security_log('login_repeated_failure', 'critical', 401, [
                'detail'             => 'gagal>=' . SECURITY_LOG_BRUTE_THRESHOLD . ' dalam ' . SECURITY_LOG_BRUTE_WINDOW_MIN . ' menit',
                'dedupe_seconds'     => SECURITY_LOG_BRUTE_WINDOW_MIN * 60,
                'dedupe_by_endpoint' => false,
            ]);
        }
    } catch (Throwable $e) {
        security_log_internal_error($e);
    }
}

/** Akses endpoint admin tanpa sesi valid (401 ADM-4012). Dedupe 60 detik per IP+endpoint. */
function security_log_unauthenticated(string $reason): void
{
    try {
        $written = security_log('admin_unauthenticated', 'warning', 401, [
            'detail'         => $reason,
            'dedupe_seconds' => 60,
        ]);
        if ($written) {
            $ip = security_log_client_ip();
            if ($ip !== null
                && security_log_count(security_log_pdo(), 'admin_unauthenticated', $ip, SECURITY_LOG_PROBE_WINDOW_MIN) >= SECURITY_LOG_PROBE_THRESHOLD) {
                security_log('admin_probe_suspected', 'critical', 401, [
                    'detail'             => 'banyak akses admin tanpa sesi',
                    'dedupe_seconds'     => SECURITY_LOG_PROBE_WINDOW_MIN * 60,
                    'dedupe_by_endpoint' => false,
                ]);
            }
        }
    } catch (Throwable $e) {
        security_log_internal_error($e);
    }
}

/** Request ke API admin dari Origin yang tidak ada di ADMIN_ALLOWED_ORIGINS dan bukan situs sendiri. */
function security_log_foreign_origin(string $origin): void
{
    try {
        $originHost = parse_url($origin, PHP_URL_HOST);
        $selfHost   = strtolower((string) preg_replace('/:\d+$/', '', (string) ($_SERVER['HTTP_HOST'] ?? '')));
        if (is_string($originHost) && strtolower($originHost) === $selfHost) {
            return; // permintaan dari situs sendiri (same-origin)
        }
        security_log('admin_foreign_origin', 'warning', null, [
            'detail'         => 'origin=' . security_log_clean($origin, 80),
            'dedupe_seconds' => 300,
        ]);
    } catch (Throwable $e) {
        security_log_internal_error($e);
    }
}
