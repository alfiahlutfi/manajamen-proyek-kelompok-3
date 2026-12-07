-- backend/database/migrations/001_create_security_event_log.sql
-- Tabel catatan kejadian keamanan (login, logout, akses admin tanpa sesi, dst).
--
-- Kompatibel: MySQL 8.0.x (lokal/CI) dan MariaDB 11.x (InfinityFree).
-- Aman dijalankan ulang (IF NOT EXISTS). TIDAK menyentuh tabel lain.
-- Tanpa foreign key: menghapus admin tidak menghapus/menghambat log.
--
-- Cara pakai (produksi): phpMyAdmin -> pilih database -> tab SQL -> tempel -> Go.
-- Kode aplikasi tetap berjalan normal SEBELUM tabel ini dibuat (logger gagal diam-diam).

CREATE TABLE IF NOT EXISTS `security_event_log` (
  `id`              BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  `created_at`      DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,  -- kapan kejadian (jam server DB)
  `event_type`      VARCHAR(40)      NOT NULL,                            -- jenis kejadian, lihat daftar di docs
  `severity`        VARCHAR(10)      NOT NULL DEFAULT 'info',             -- info | warning | critical
  `http_status`     SMALLINT UNSIGNED NULL,                               -- status HTTP yang dikirim ke klien
  `admin_id`        INT              NULL,                                -- id admin bila akunnya dikenal
  `identifier_hash` CHAR(16)         NULL,                                -- potongan hash username yang TIDAK dikenal (bukan username asli)
  `ip_address`      VARCHAR(45)      NULL,                                -- IPv4/IPv6 sumber permintaan
  `http_method`     VARCHAR(10)      NULL,
  `endpoint`        VARCHAR(120)     NULL,                                -- path saja, tanpa query string
  `user_agent`      VARCHAR(160)     NULL,                                -- dipotong, hanya karakter ASCII
  `request_id`      CHAR(12)         NULL,                                -- pengait antar-log (dipakai juga application log nanti)
  `detail`          VARCHAR(120)     NULL,                                -- kode alasan singkat, bukan data pengguna
  PRIMARY KEY (`id`),
  KEY `idx_created_at`      (`created_at`),
  KEY `idx_type_time`       (`event_type`, `created_at`),
  KEY `idx_ip_type_time`    (`ip_address`, `event_type`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ROLLBACK (hanya bila ingin membatalkan; menghapus seluruh isi log):
-- DROP TABLE IF EXISTS `security_event_log`;
