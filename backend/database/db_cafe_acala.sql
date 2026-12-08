-- phpMyAdmin SQL Dump
-- version 5.2.0
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Dec 08, 2026 at 05:05 AM
-- Server version: 8.0.30
-- PHP Version: 8.1.10

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `db_cafe_acala`
--

-- --------------------------------------------------------

--
-- Table structure for table `admin`
--

CREATE TABLE `admin` (
  `id` int NOT NULL,
  `username` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `password_hash` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` enum('aktif','nonaktif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `admin`
--

INSERT INTO `admin` (`id`, `username`, `password_hash`, `status`, `created_at`, `updated_at`) VALUES
(1, 'admin', '$2y$10$M8kUR4T23xii7GoUxSHAPuKzRmziwj.z.Gw/bpuxnG5TYtrAQR2xq', 'aktif', '2026-10-07 04:18:13', '2026-10-07 04:18:13'),
(2, 'admin_nonaktif', '$2y$10$gMAFtqASCRc8uvlCiZHcuexICvbzrXtA9BWRq94fD4Xb8cTKij5uW', 'nonaktif', '2026-12-02 05:07:45', '2026-12-02 05:07:45');

-- --------------------------------------------------------

--
-- Table structure for table `app_error_log`
--

CREATE TABLE `app_error_log` (
  `id` bigint UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `severity` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'error',
  `error_code` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `exception_class` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `exception_code` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `message` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `file` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `line` int UNSIGNED DEFAULT NULL,
  `http_method` varchar(10) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `endpoint` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `http_status` smallint UNSIGNED DEFAULT NULL,
  `request_id` char(12) COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `area`
--

CREATE TABLE `area` (
  `id` int NOT NULL,
  `nama_area` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `foto` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `urutan` int NOT NULL DEFAULT '0',
  `status` enum('aktif','nonaktif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `area`
--

INSERT INTO `area` (`id`, `nama_area`, `foto`, `urutan`, `status`, `created_at`, `updated_at`) VALUES
(1, 'Indoor tertutup lantai 1', 'uploads/area/indoor-tertutup-lantai1.png', 1, 'aktif', '2026-10-07 05:38:42', '2026-11-08 11:59:43'),
(2, 'Indoor depan kasir', 'uploads/area/indoor-depan-kasir.png', 2, 'aktif', '2026-10-07 05:38:42', '2026-11-08 12:00:34'),
(3, 'Outdoor lantai 1', 'uploads/area/outdoor-lantai1.png', 3, 'aktif', '2026-10-07 05:38:42', '2026-11-08 12:01:18'),
(4, 'Outdoor lantai 2', 'uploads/area/outdoor-lantai2.png', 4, 'aktif', '2026-11-08 12:03:06', '2026-11-08 12:03:06');

-- --------------------------------------------------------

--
-- Table structure for table `cafe`
--

CREATE TABLE `cafe` (
  `id` int NOT NULL,
  `deskripsi` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `foto` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `judul_deskripsi` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `judul_reservasi` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `deskripsi_reservasi` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `foto_reservasi` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `alamat` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `link_maps` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `maps_embed_url` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `whatsapp` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `email` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `instagram` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `tiktok` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `cafe`
--

INSERT INTO `cafe` (`id`, `deskripsi`, `foto`, `judul_deskripsi`, `judul_reservasi`, `deskripsi_reservasi`, `foto_reservasi`, `alamat`, `link_maps`, `maps_embed_url`, `whatsapp`, `email`, `instagram`, `tiktok`, `updated_at`) VALUES
(1, 'Acala Coffee & Eatery adalah coffee & eatery yang berada di kawasan Pasawahan, kaki Gunung Ciremai, sekitar 30 menit dari Cirebon dan 1 jam dari Majalengka. Konsepnya menggabungkan coffee shop, ruang nongkrong, dan tempat untuk bekerja dengan suasana industrial garden. Acala memiliki area indoor, outdoor, dan rooftop dengan daya tarik utama berupa suasana terbuka, pemandangan persawahan, serta Gunung Ciremai.', 'uploads/cafe/gambar-about.png', 'Unfinished Escape', 'Acala Reservation', 'Reservasi dapat dilakukan langsung melalui form di website, sehingga proses booking jadi lebih praktis dan cepat. Kamu bisa memilih meja indoor dengan nuansa hangat atau outdoor dengan atmosfer alami sesuai preferensi.', 'uploads/cafe/gambar-reservasi.png', 'Jl. Pasawahan, Pasawahan, Kec. Pasawahan, Kabupaten Kuningan, Jawa Barat 45559', 'https://maps.app.goo.gl/YJC855MqBPNThfi36', 'https://www.google.com/maps/embed?pb=!1m18!1m12!1m3!1d3961.7813415546134!2d108.42684257364743!3d-6.796437466467504!2m3!1f0!2f0!3f0!3m2!1i1024!2i768!4f13.1!3m3!1m2!1s0x2e6f1f4d5b9a85e3%3A0x52857f90ac4c3a82!2sAcala%20Coffee%20%26%20Eatery!5e0!3m2!1sid!2sid!4v1791342172402!5m2!1sid!2sid', '+62 821 626 850 17', 'naulaalfiyatull@gmail.com', 'https://www.instagram.com/acala_cne', 'https://vm.tiktok.com/ZS9DCyE8Ttnvg-zngAg/', '2026-11-22 04:20:11');

-- --------------------------------------------------------

--
-- Table structure for table `carousel`
--

CREATE TABLE `carousel` (
  `id` int NOT NULL,
  `id_event` int NOT NULL,
  `urutan` int NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `carousel`
--

INSERT INTO `carousel` (`id`, `id_event`, `urutan`, `created_at`, `updated_at`) VALUES
(1, 1, 1, '2026-10-07 04:38:35', '2026-11-08 17:27:14'),
(2, 2, 2, '2026-10-07 05:16:04', '2026-11-08 17:27:23'),
(3, 3, 3, '2026-10-07 05:16:04', '2026-11-08 17:27:33');

-- --------------------------------------------------------

--
-- Table structure for table `event`
--

CREATE TABLE `event` (
  `id` int NOT NULL,
  `nama` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `slug` varchar(170) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `deskripsi` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `foto` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `tanggal` date DEFAULT NULL,
  `waktu` time DEFAULT NULL,
  `lokasi` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` enum('aktif','nonaktif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `event`
--

INSERT INTO `event` (`id`, `nama`, `slug`, `deskripsi`, `foto`, `tanggal`, `waktu`, `lokasi`, `status`, `created_at`, `updated_at`) VALUES
(1, 'Perpisahan Staff Puskesmas Pasawahan', 'perpisahan-staff-puskesmas-pasawahan', 'Perpisahan memang selalu menyisakan sunyi, tetapi kebersamaan yang telah kita ukir di tempat ini takkan pernah terganti. Langkah baru telah memanggil, namun ruang cerita kita di sini akan selalu abadi. Terima kasih untuk perjuangan dan tawa yang pernah ada.', 'uploads/event/perpisahan-staff-puskesmas.png', '2022-11-28', '10:00:00', 'Acala Cafe & Eatery', 'aktif', '2026-10-07 04:48:25', '2026-11-16 05:00:31'),
(2, 'Perpisahan Ultras Budi Bhakti', 'perpisahan-ultras-budi-bhakti', 'Solidaritas tidak diukur dari seberapa lama kita bersama, melainkan dari jejak loyalitas dan cerita yang kita bangun bersama. Malam ini tirai ditutup, tetapi semangat dan kenangan persaudaraan ini akan terus hidup. Satu kebersamaan, sejuta cerita.', 'uploads/event/perpisahan-ultras-budi-bhakti.png', '2023-06-07', '20:00:00', 'Acala Cafe & Eatery', 'aktif', '2026-10-07 04:50:16', '2026-11-16 05:00:42'),
(3, 'Pernikahan Galih dan Vera ', 'pernikahan-galih-dan-vera', 'Perjalanan dua hati kini resmi berpadu dalam satu ikatan suci, ditemani doa hangat dari orang-orang tersayang. Pesta boleh usai, tetapi lembaran baru penuh cinta baru saja dimulai. Selamat merajut masa depan, Galih dan Vera.', 'uploads/event/pernikahan-galih-dan-vera.png', '2023-06-08', '08:00:00', 'Acala Cafe & Eatery', 'aktif', '2026-10-07 04:52:32', '2026-11-20 12:21:33'),
(4, 'Manesa Famiglia', 'manesa-famiglia', 'Rumah terbaik adalah mereka yang selalu ada dalam suka maupun duka. Waktu boleh berganti, namun kehangatan dan canda tawa di lingkaran kecil ini akan selalu menemukan jalannya untuk pulang. Sebuah ikatan tulus, selamanya berbekas.', 'uploads/event/manesa-famiglia.png', '2023-06-08', '20:00:00', 'Acala Cafe & Eatery', 'aktif', '2026-11-06 09:35:20', '2026-11-16 05:01:06'),
(5, 'Keluarga Besar Bidan Puskesmas Krangkeng', 'keluarga-besar-bidan-puskesmas-krangkeng', 'Di balik lelahnya melayani dan menjaga kesehatan sesama, tersimpan tawa dan cerita indah yang kita bagi bersama. Sejenak melepas penat, merajut erat tali silaturahmi yang tak lekang oleh waktu. Tenaga boleh lelah, tapi kenangannya indah.', 'uploads/event/keluarga-besar-bidan-puskesmas-krangkeng.png', '2023-07-16', '14:00:00', 'Acala Cafe & Eatery', 'aktif', '2026-11-06 09:35:20', '2026-11-16 05:01:20'),
(6, 'Imagination Music', 'imagination-music', 'Alunan melodi boleh saja berhenti berdenting, namun resonansi malam penuh kehangatan ini akan tetap tinggal di hati. Menikmati akhir pekan bersama alunan rasa, menyatu dalam harmoni malam yang tak terlupakan.', 'uploads/event/imagination-music.png', '2026-09-19', '20:00:00', 'Acala Cafe & Eatery', 'aktif', '2026-11-06 10:02:09', '2026-11-16 05:01:32'),
(7, 'QTHA Entertaiment', 'qtha-entertaiment', 'Panggung gemerlap malam itu telah usai menyisakan riuh bahagia yang mendalam. Bukan hanya tentang hiburan yang disajikan, melainkan tentang senyum dan kebersamaan yang kita ciptakan bersama di bawah satu atap.', 'uploads/event/qtha-entertaiment.png', '2026-11-14', '20:00:00', 'Acala Cafe & Eatery', 'aktif', '2026-11-06 10:02:09', '2026-11-16 05:02:06');

-- --------------------------------------------------------

--
-- Table structure for table `gallery`
--

CREATE TABLE `gallery` (
  `id` int NOT NULL,
  `judul` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `foto` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `urutan` int NOT NULL DEFAULT '0',
  `status` enum('aktif','nonaktif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `gallery`
--

INSERT INTO `gallery` (`id`, `judul`, `foto`, `urutan`, `status`, `created_at`, `updated_at`) VALUES
(1, 'Crafted with passion, served with soul.', 'uploads/gallery/gallery-cafe3.png', 1, 'aktif', '2026-10-20 06:56:49', '2026-12-02 04:55:28'),
(2, 'Sip slow, vibe high.', 'uploads/gallery/gallery-cafe1.png', 2, 'aktif', '2026-10-30 06:13:24', '2026-12-02 04:55:28'),
(3, 'Warm bakes, warm hearts.', 'uploads/gallery/gallery-cafe2.png', 3, 'aktif', '2026-10-30 06:13:24', '2026-12-02 04:55:29'),
(4, 'Crafted with passion, served with soul.', 'uploads/gallery/gallery-cafe3.png', 4, 'aktif', '2026-10-30 06:13:24', '2026-12-02 04:55:28'),
(5, 'Sweet sips, good trips.', 'uploads/gallery/gallery-cafe4.png', 5, 'aktif', '2026-10-30 06:13:24', '2026-12-02 04:55:29'),
(6, 'Good coffee, better company.', 'uploads/gallery/gallery-cafe5.png', 6, 'aktif', '2026-11-02 04:32:22', '2026-12-02 04:55:29'),
(7, 'Clear minds, open skies.', 'uploads/gallery/gallery-cafe6.png', 7, 'aktif', '2026-11-02 04:32:22', '2026-12-02 04:55:29'),
(8, 'Chill nights, bright ideas.', 'uploads/gallery/gallery-cafe7.png', 8, 'aktif', '2026-11-02 04:32:22', '2026-12-02 04:55:29'),
(9, 'Golden hour, golden pour.', 'uploads/gallery/gallery-cafe8.png', 9, 'aktif', '2026-11-02 04:32:22', '2026-12-02 04:55:29'),
(10, 'Stay grounded, sip green.', 'uploads/gallery/gallery-cafe9.png', 10, 'aktif', '2026-11-02 04:32:22', '2026-12-02 04:55:29'),
(11, 'Find your flow at Acala.', 'uploads/gallery/gallery-cafe10.png', 11, 'aktif', '2026-11-02 04:32:22', '2026-12-02 04:55:29'),
(12, 'Sweet crunch, golden touch.', 'uploads/gallery/gallery-cafe11.png', 12, 'aktif', '2026-11-03 03:21:51', '2026-12-02 04:55:29');

-- --------------------------------------------------------

--
-- Table structure for table `menu`
--

CREATE TABLE `menu` (
  `id` int NOT NULL,
  `category_id` int NOT NULL,
  `nama` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `slug` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `deskripsi` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `harga` int NOT NULL,
  `foto` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `label` enum('best_seller','new','signature') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `urutan` int NOT NULL DEFAULT '0',
  `status` enum('aktif','nonaktif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `menu`
--

INSERT INTO `menu` (`id`, `category_id`, `nama`, `slug`, `deskripsi`, `harga`, `foto`, `label`, `urutan`, `status`, `created_at`, `updated_at`) VALUES
(1, 1, 'Cafe Latte', 'cafe-latte', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 14000, 'uploads/menu/sample.png', 'new', 1, 'aktif', '2026-10-13 07:56:12', '2026-11-04 09:43:25'),
(2, 1, 'Cappuccino', 'cappuccino', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 16000, 'uploads/menu/sample.png', 'best_seller', 2, 'aktif', '2026-10-13 07:56:12', '2026-11-30 03:26:02'),
(3, 1, 'Mochoccino', 'mochoccino', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 7, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(4, 1, 'Cafe Latte Vanilla', 'cafe-latte-vanilla', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 8, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(5, 1, 'Cafe Latte Caramel', 'cafe-latte-caramel', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 9, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(6, 1, 'Cafe Latte Hazelnut', 'cafe-latte-hazelnut', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 10, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(7, 1, 'Cafe Latte Tiramisu', 'cafe-latte-tiramisu', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 11, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(8, 1, 'Cafe Latte Salted Caramel', 'cafe-latte-salted-caramel', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 12, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(9, 1, 'Comel', 'comel', 'Hanya tersedia dingin (ice only).', 20000, 'uploads/menu/sample.png', NULL, 13, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(10, 1, 'Acala Basic', 'acala-basic', 'Hanya tersedia dingin (ice only).', 18000, 'uploads/menu/acala-basic.png', 'signature', 4, 'aktif', '2026-10-13 07:56:12', '2026-11-03 15:09:08'),
(11, 1, 'Hammock', 'hammock', 'Hanya tersedia dingin (ice only).', 20000, 'uploads/menu/sample.png', NULL, 14, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(12, 1, 'Bootcamp', 'bootcamp', 'Hanya tersedia dingin (ice only).', 20000, 'uploads/menu/sample.png', NULL, 15, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(13, 1, 'Salted Caramel Mocca', 'salted-caramel-mocca', 'Hanya tersedia dingin (ice only).', 20000, 'uploads/menu/sample.png', NULL, 16, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(14, 1, 'Matchaccino', 'matchaccino', 'Hanya tersedia dingin (ice only).', 20000, 'uploads/menu/sample.png', NULL, 17, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(15, 1, 'Red Fusion', 'red-fusion', 'Hanya tersedia dingin (ice only).', 20000, 'uploads/menu/sample.png', NULL, 18, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(16, 1, 'Butterscotch Sea Salt Latte', 'butterscotch-sea-salt', 'Hanya tersedia dingin (ice only).', 22000, 'uploads/menu/Butterscoth Sea Salt Latte.png', 'signature', 5, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:45:48'),
(17, 2, 'Americano', 'americano', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 13000, 'uploads/menu/sample.png', NULL, 19, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(18, 2, 'Long Black', 'long-black', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 13000, 'uploads/menu/sample.png', NULL, 20, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(19, 2, 'Romano', 'romano', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/sample.png', NULL, 21, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(20, 2, 'Acala Basic 1.000 ml', 'acala-basic-1000ml', 'Tambahan shot: double shot +Rp4.000, triple shot +Rp6.000.', 80000, 'uploads/menu/Acala Basic 1000ml.png', NULL, 22, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:46:23'),
(21, 3, 'French Press', 'french-press', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/sample.png', NULL, 23, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(22, 3, 'V60 Japanese', 'v60-japanese', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 24, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(23, 3, 'Aeropress', 'aeropress', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 25, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(24, 3, 'Vietnam Drip', 'vietnam-drip', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/sample.png', NULL, 26, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(25, 3, 'Tubruk', 'tubruk', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 10000, 'uploads/menu/sample.png', NULL, 27, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(26, 4, 'Mango Butterfly', 'mango-butterfly', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/Mango Butterfly.png', NULL, 28, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:05:39'),
(27, 6, 'Green Lady', 'green-lady', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 16000, 'uploads/menu/Green Lady.png', NULL, 29, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:03:04'),
(28, 4, 'Lemon Citrus', 'lemon-citrus', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 16000, 'uploads/menu/sample.png', NULL, 30, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:54:59'),
(29, 4, 'Sunrise', 'sunrise', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/Sunrise.png', NULL, 31, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:09:23'),
(30, 4, 'Cira Aquamarine', 'cira-aquamarine', 'Savor the perfect blend of citrus and coconut in every sip.', 18000, 'uploads/menu/Cira Aquamarine.png', NULL, 32, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:00:10'),
(31, 5, 'Chocolate', 'chocolate', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/Chocolate.png', NULL, 33, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:58:55'),
(32, 5, 'Matcha', 'matcha', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/Matcha.png', NULL, 34, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:07:00'),
(33, 5, 'Bubblegum', 'bubblegum', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 16000, 'uploads/menu/Bubble Gum.png', NULL, 35, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:51:30'),
(34, 5, 'Taro', 'taro', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 16000, 'uploads/menu/Taro.png', NULL, 36, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:09:46'),
(35, 5, 'Red Velvet', 'red-velvet', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/Red Velvet.png', NULL, 37, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:07:52'),
(36, 5, 'Cookies n Cream', 'cookies-n-cream', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/Cookies and Cream.png', NULL, 38, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:02:14'),
(37, 5, 'Matcha Orange', 'matcha-orange', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/Matcha Orange.png', NULL, 39, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:06:32'),
(38, 5, 'Lotus Matcha Coco', 'lotus-matcha-coco', 'Matcha yang smooth, creamy dan penuh karakter.', 20000, 'uploads/menu/Lotus Matcha Coco.png', 'signature', 6, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:04:20'),
(39, 5, 'Matcha Mango', 'matcha-mango', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/Matcha Manggo.png', NULL, 40, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:06:05'),
(40, 6, 'Orange', 'orange', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 16000, 'uploads/menu/Orange.png', NULL, 41, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:10:00'),
(41, 6, 'Strawberry', 'strawberry', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/Strawberry.png', NULL, 42, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:09:00'),
(42, 6, 'Mango', 'mango', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/Manggo.png', NULL, 43, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:10:16'),
(43, 7, 'Lemon Tea', 'lemon-tea', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 13000, 'uploads/menu/sample.png', NULL, 44, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(44, 7, 'Lychee Tea', 'lychee-tea', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 14000, 'uploads/menu/sample.png', NULL, 45, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(45, 7, 'Tea', 'tea', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 10000, 'uploads/menu/sample.png', NULL, 46, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(46, 7, 'Mineral Water', 'mineral-water', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 6000, 'uploads/menu/sample.png', NULL, 47, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(47, 8, 'Elmacho', 'elmacho', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 16000, 'uploads/menu/sample.png', NULL, 48, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(48, 8, 'Affogato', 'affogato', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/Affogato.png', NULL, 49, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:49:06'),
(49, 9, 'Croissant Butter', 'croissant-butter', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/sample.png', NULL, 50, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(50, 9, 'Croissant Dark Chocolate', 'croissant-dark-chocolate', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/sample.png', NULL, 51, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(51, 9, 'Croissant Matcha Biscoff', 'croissant-matcha-biscoff', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/sample.png', NULL, 52, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(52, 9, 'Croissant White Chocolate', 'croissant-white-chocolate', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/sample.png', NULL, 53, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(53, 9, 'Crombolloni Dark Chocolate', 'crombolloni-dark-chocolate', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/sample.png', NULL, 54, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(54, 9, 'Crombolloni White Chocolate', 'crombolloni-white-chocolate', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/sample.png', NULL, 55, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(55, 9, 'Crombolloni Matcha Biscoff', 'crombolloni-matcha-biscoff', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/sample.png', NULL, 56, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(56, 10, 'Snack Acala', 'snack-acala', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/sample.png', NULL, 57, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(57, 10, 'Cireng Ayam Suwir', 'cireng-ayam-suwir', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/Cireng Ayam Suwir.png', NULL, 58, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:00:43'),
(58, 10, 'Pisang Krispi', 'pisang-krispi', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/sample.png', NULL, 59, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(59, 10, 'Nugget Isi 5', 'nugget-isi-5', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 14000, 'uploads/menu/sample.png', NULL, 60, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(60, 10, 'Nugget Isi 10', 'nugget-isi-10', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 61, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(61, 10, 'Co Cheese', 'co-cheese', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 15000, 'uploads/menu/sample.png', NULL, 62, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(62, 10, 'Costick', 'costick', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 14000, 'uploads/menu/sample.png', NULL, 63, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(63, 11, 'Ricebowl Chicken Blackpepper', 'ricebowl-chicken-blackpepper', 'Semangkuk nasi yang terdiri dari telor, daging ayam, sambal menambah pedas makan tentu saja bisa memesan makanan tingkat kepedasan sesuai selera pengunjung.', 18000, 'uploads/menu/Chicken Rice Bowl Blackpaper.png', NULL, 64, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:55:12'),
(64, 11, 'Ricebowl Ayam Sambal Matah', 'ricebowl-ayam-sambal-matah', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/sample.png', NULL, 65, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(65, 11, 'Ricebowl Chicken Katsu', 'ricebowl-chicken-katsu', 'Chicken katsu adalah versi ayam goreng crispy khas Jepang, biasanya ditempati bumbu tonkatsu yaitu saus barbeku manis dan gurih.', 18000, 'uploads/menu/Chicken Katsu.png', NULL, 66, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:57:58'),
(66, 11, 'Nasi Goreng', 'nasi-goreng', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/sample.png', NULL, 67, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(67, 11, 'Ayam Geprek', 'ayam-geprek', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/sample.png', NULL, 68, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(68, 11, 'Ayam Saus Mentega', 'ayam-saus-mentega', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/Ayam Saus Mentega.png', NULL, 69, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:49:41'),
(69, 11, 'Sate Taichan', 'sate-taichan', 'Tambahan: nasi atau lontong.', 20000, 'uploads/menu/Sate Taichan.png', NULL, 70, 'aktif', '2026-10-13 07:56:12', '2026-11-15 13:08:16'),
(70, 11, 'Spicy Wings', 'spicy-wings', 'Tambahan: nasi atau french fries.', 20000, 'uploads/menu/sample.png', NULL, 71, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(71, 11, 'Acala Noodle Soup', 'acala-noodle-soup', 'Menu ini merupakan inovasi kami dan menu sebelumnya yaitu mie Acala.\r\nMungkin bisa disebut mie Acala yang ada kuahnya.', 20000, 'uploads/menu/Acala Noddle Soup.png', NULL, 72, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:56:30'),
(72, 11, 'Mie Acala', 'mie-acala', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 18000, 'uploads/menu/sample.png', NULL, 73, 'aktif', '2026-10-13 07:56:12', '2026-11-02 13:55:00'),
(73, 12, 'Cheese Beef Burger', 'cheese-beef-burger', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 22000, 'uploads/menu/Burger.png', NULL, 74, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:51:55'),
(74, 12, 'Cheese Chicken Burger', 'cheese-chicken-burger', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/Burger.png', NULL, 75, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:52:13'),
(75, 12, 'Cheese Egg Burger', 'cheese-egg-burger', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Morbi egestas velit nibh, a maximus tortor malesuada quis. Duis et varius est.', 20000, 'uploads/menu/Burger.png', NULL, 76, 'aktif', '2026-10-13 07:56:12', '2026-11-15 12:52:32'),
(76, 13, 'Lotus Nut Cloudshake', 'lotus-nut-cloudshake', 'Milkshake creamy dengan rasa Biscoff yang rich dan bikin nagih.', 20000, 'uploads/menu/lotus-nut-cloudshake.png', 'signature', 3, 'aktif', '2026-10-19 02:54:01', '2026-11-30 03:25:40');

-- --------------------------------------------------------

--
-- Table structure for table `menu_category`
--

CREATE TABLE `menu_category` (
  `id` int NOT NULL,
  `nama` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `slug` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `urutan` int NOT NULL DEFAULT '0',
  `status` enum('aktif','nonaktif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `menu_category`
--

INSERT INTO `menu_category` (`id`, `nama`, `slug`, `urutan`, `status`, `created_at`, `updated_at`) VALUES
(1, 'Milk Based Coffe', 'milk-based-coffe', 1, 'aktif', '2026-10-07 05:24:56', '2026-11-16 04:59:37'),
(2, 'Black Coffe', 'black-coffe', 2, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(3, 'Manual Brew', 'manual-brew', 3, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(4, 'Moctail', 'moctail', 4, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(5, 'Milk Based', 'milk-based', 5, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(6, 'Mojito', 'mojito', 6, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(7, 'Tea', 'tea', 7, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(8, 'Dessert', 'dessert', 8, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(9, 'Pastry', 'pastry', 9, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(10, 'Snack', 'snack', 10, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(11, 'Main Course', 'main-course', 11, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(12, 'Light Meal', 'light-meal', 12, 'aktif', '2026-10-07 05:24:56', '2026-10-07 05:24:56'),
(13, 'Milkshake', 'milkshake', 13, 'aktif', '2026-10-19 02:51:54', '2026-11-30 03:26:03');

-- --------------------------------------------------------

--
-- Table structure for table `menu_pilihan`
--

CREATE TABLE `menu_pilihan` (
  `menu_id` int NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `menu_pilihan`
--

INSERT INTO `menu_pilihan` (`menu_id`, `created_at`) VALUES
(10, '2026-12-02 04:12:34'),
(16, '2026-12-02 04:12:34'),
(38, '2026-12-02 04:12:34'),
(76, '2026-12-02 04:12:34');

-- --------------------------------------------------------

--
-- Table structure for table `menu_pilihan_pengaturan`
--

CREATE TABLE `menu_pilihan_pengaturan` (
  `id` tinyint UNSIGNED NOT NULL,
  `label` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `menu_pilihan_pengaturan`
--

INSERT INTO `menu_pilihan_pengaturan` (`id`, `label`, `updated_at`) VALUES
(1, 'signature', '2026-12-02 04:12:06');

-- --------------------------------------------------------

--
-- Table structure for table `operating_hours`
--

CREATE TABLE `operating_hours` (
  `id` int NOT NULL,
  `cafe_id` int NOT NULL,
  `hari` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `urutan` int NOT NULL DEFAULT '0',
  `is_closed` tinyint(1) NOT NULL DEFAULT '0',
  `jam_buka` time DEFAULT NULL,
  `jam_tutup` time DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `operating_hours`
--

INSERT INTO `operating_hours` (`id`, `cafe_id`, `hari`, `urutan`, `is_closed`, `jam_buka`, `jam_tutup`, `created_at`, `updated_at`) VALUES
(1, 1, 'Monday', 1, 0, '11:00:00', '22:00:00', '2026-10-07 05:36:09', '2026-11-06 09:27:05'),
(2, 1, 'Tuesday', 2, 0, '11:00:00', '22:00:00', '2026-10-07 05:36:09', '2026-11-06 09:27:18'),
(3, 1, 'Wednesday', 3, 0, '11:00:00', '22:00:00', '2026-10-07 05:36:09', '2026-11-06 09:27:45'),
(4, 1, 'Thursday', 4, 0, '09:00:00', '22:00:00', '2026-10-07 05:36:09', '2026-11-06 09:28:13'),
(5, 1, 'Friday', 5, 0, '09:00:00', '22:00:00', '2026-10-07 05:36:09', '2026-10-07 05:36:09'),
(6, 1, 'Saturday', 6, 0, '09:00:00', '22:00:00', '2026-10-07 05:36:09', '2026-10-07 05:36:09'),
(7, 1, 'Sunday', 7, 0, '09:00:00', '22:00:00', '2026-10-07 05:36:09', '2026-10-07 05:36:09');

-- --------------------------------------------------------

--
-- Table structure for table `reservation_rule`
--

CREATE TABLE `reservation_rule` (
  `id` int NOT NULL,
  `id_area` int DEFAULT NULL,
  `judul` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `isi` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `urutan` int NOT NULL DEFAULT '0',
  `status` enum('aktif','nonaktif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `reservation_rule`
--

INSERT INTO `reservation_rule` (`id`, `id_area`, `judul`, `isi`, `urutan`, `status`, `created_at`, `updated_at`) VALUES
(1, NULL, 'Waktu Kedatangan', 'Pelanggan diwajibkan datang minimal 10 menit sebelum waktu reservasi yang telah ditentukan.', 1, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(2, NULL, 'Perubahan Jumlah Pengunjung', 'Apabila terdapat perubahan jumlah pengunjung, pelanggan diharapkan menginformasikannya kepada pihak Café Acala melalui WhatsApp.', 2, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(3, 1, 'Kapasitas Indoor Tertutup Lantai 1', 'Kapasitas maksimal untuk area Indoor tertutup lantai 1 adalah 15 orang.', 3, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(4, 2, 'Kapasitas Indoor Depan Kasir', 'Kapasitas maksimal untuk area Indoor depan kasir adalah 10 orang.', 4, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(5, 4, 'Kapasitas Outdoor Lantai 2', 'Kapasitas maksimal untuk area Outdoor lantai 2 adalah 12 orang.', 5, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(6, 3, 'Kapasitas Outdoor Lantai 1', 'Kapasitas maksimal untuk area Outdoor lantai 1 adalah 20 orang.', 6, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(7, NULL, 'Pembatalan Reservasi', 'Apabila pelanggan tidak dapat menghadiri reservasi yang telah diajukan, pelanggan diharapkan segera menginformasikan pembatalan kepada pihak Café Acala melalui WhatsApp.', 7, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(8, NULL, 'Perubahan Jadwal Reservasi', 'Apabila pelanggan ingin mengubah tanggal atau waktu reservasi, pelanggan diharapkan menginformasikannya kepada pihak Café Acala melalui WhatsApp sebelum jadwal reservasi. Perubahan akan disesuaikan dengan ketersediaan area.', 8, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(9, NULL, 'Dekorasi dan Acara Khusus', 'Pelanggan yang ingin membawa dekorasi, kue, atau mengadakan acara khusus diharapkan menginformasikannya terlebih dahulu kepada pihak Café Acala melalui WhatsApp.', 9, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42'),
(10, NULL, 'Toleransi Keterlambatan', 'Apabila pelanggan belum hadir hingga 15 menit setelah jam yang telah disepakati dan tidak ada kabar, maka reservasi dianggap batal dan area dapat digunakan oleh pelanggan lain.', 10, 'aktif', '2026-11-08 13:22:42', '2026-11-08 13:22:42');

-- --------------------------------------------------------

--
-- Table structure for table `security_event_log`
--

CREATE TABLE `security_event_log` (
  `id` bigint UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `event_type` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `severity` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'info',
  `http_status` smallint UNSIGNED DEFAULT NULL,
  `admin_id` int DEFAULT NULL,
  `identifier_hash` char(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `http_method` varchar(10) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `endpoint` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` varchar(160) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `request_id` char(12) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `detail` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `admin`
--
ALTER TABLE `admin`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `username` (`username`);

--
-- Indexes for table `app_error_log`
--
ALTER TABLE `app_error_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_created_at` (`created_at`),
  ADD KEY `idx_code_time` (`error_code`,`created_at`),
  ADD KEY `idx_sev_time` (`severity`,`created_at`);

--
-- Indexes for table `area`
--
ALTER TABLE `area`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `cafe`
--
ALTER TABLE `cafe`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `carousel`
--
ALTER TABLE `carousel`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_id_event` (`id_event`);

--
-- Indexes for table `event`
--
ALTER TABLE `event`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `slug` (`slug`);

--
-- Indexes for table `gallery`
--
ALTER TABLE `gallery`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `menu`
--
ALTER TABLE `menu`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `slug` (`slug`),
  ADD KEY `fk_menu_category` (`category_id`);

--
-- Indexes for table `menu_category`
--
ALTER TABLE `menu_category`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `slug` (`slug`);

--
-- Indexes for table `menu_pilihan`
--
ALTER TABLE `menu_pilihan`
  ADD PRIMARY KEY (`menu_id`);

--
-- Indexes for table `menu_pilihan_pengaturan`
--
ALTER TABLE `menu_pilihan_pengaturan`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `operating_hours`
--
ALTER TABLE `operating_hours`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_operating_hours_cafe` (`cafe_id`);

--
-- Indexes for table `reservation_rule`
--
ALTER TABLE `reservation_rule`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_reservation_rule_area` (`id_area`);

--
-- Indexes for table `security_event_log`
--
ALTER TABLE `security_event_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_created_at` (`created_at`),
  ADD KEY `idx_type_time` (`event_type`,`created_at`),
  ADD KEY `idx_ip_type_time` (`ip_address`,`event_type`,`created_at`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `admin`
--
ALTER TABLE `admin`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `app_error_log`
--
ALTER TABLE `app_error_log`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `area`
--
ALTER TABLE `area`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `cafe`
--
ALTER TABLE `cafe`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `carousel`
--
ALTER TABLE `carousel`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `event`
--
ALTER TABLE `event`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `gallery`
--
ALTER TABLE `gallery`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `menu`
--
ALTER TABLE `menu`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=77;

--
-- AUTO_INCREMENT for table `menu_category`
--
ALTER TABLE `menu_category`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT for table `operating_hours`
--
ALTER TABLE `operating_hours`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `reservation_rule`
--
ALTER TABLE `reservation_rule`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `security_event_log`
--
ALTER TABLE `security_event_log`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `carousel`
--
ALTER TABLE `carousel`
  ADD CONSTRAINT `fk_carousel_event` FOREIGN KEY (`id_event`) REFERENCES `event` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `menu`
--
ALTER TABLE `menu`
  ADD CONSTRAINT `fk_menu_category` FOREIGN KEY (`category_id`) REFERENCES `menu_category` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

--
-- Constraints for table `menu_pilihan`
--
ALTER TABLE `menu_pilihan`
  ADD CONSTRAINT `fk_menu_pilihan_menu` FOREIGN KEY (`menu_id`) REFERENCES `menu` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `operating_hours`
--
ALTER TABLE `operating_hours`
  ADD CONSTRAINT `fk_operating_hours_cafe` FOREIGN KEY (`cafe_id`) REFERENCES `cafe` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `reservation_rule`
--
ALTER TABLE `reservation_rule`
  ADD CONSTRAINT `fk_reservation_rule_area` FOREIGN KEY (`id_area`) REFERENCES `area` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
