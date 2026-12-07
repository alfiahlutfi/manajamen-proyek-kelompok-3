-- backend/database/migrations/002_create_app_error_log.sql
-- Tabel catatan kesalahan aplikasi/backend (exception, gagal koneksi DB, fatal error, respons 5xx).
-- TERPISAH dari security_event_log: isinya masalah teknis, bukan aktivitas pengguna.
--
-- Kompatibel: MySQL 8.0.x dan MariaDB 11.x. Aman dijalankan ulang (IF NOT EXISTS).
-- Tidak menyentuh tabel lain. Kode tetap berjalan normal sebelum tabel ini dibuat.

CREATE TABLE IF NOT EXISTS `app_error_log` (
  `id`              BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  `created_at`      DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,  -- waktu kejadian (jam server DB)
  `severity`        VARCHAR(10)       NOT NULL DEFAULT 'error',            -- warning | error | fatal
  `error_code`      VARCHAR(20)       NULL,                                -- kode API yang dikirim ke klien, mis. ARE-5002, SYS-5001
  `exception_class` VARCHAR(80)       NULL,                                -- mis. PDOException
  `exception_code`  VARCHAR(20)       NULL,                                -- SQLSTATE/kode driver, mis. 23000/1062
  `message`         VARCHAR(255)      NULL,                                -- pesan yang SUDAH disanitasi (tanpa nilai data, host DB, path)
  `file`            VARCHAR(120)      NULL,                                -- path relatif terhadap folder backend/
  `line`            INT UNSIGNED      NULL,
  `http_method`     VARCHAR(10)       NULL,
  `endpoint`        VARCHAR(120)      NULL,                                -- path saja, tanpa query string
  `http_status`     SMALLINT UNSIGNED NULL,
  `request_id`      CHAR(12)          NULL,                                -- sama dengan header X-Request-Id & security_event_log
  PRIMARY KEY (`id`),
  KEY `idx_created_at`   (`created_at`),
  KEY `idx_code_time`    (`error_code`, `created_at`),
  KEY `idx_sev_time`     (`severity`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ROLLBACK (menghapus seluruh isi log error):
-- DROP TABLE IF EXISTS `app_error_log`;
