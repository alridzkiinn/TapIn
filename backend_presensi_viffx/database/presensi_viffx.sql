-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 03, 2026 at 05:42 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `presensi_viffx`
--

-- --------------------------------------------------------

--
-- Table structure for table `admin`
--

DROP TABLE IF EXISTS `admin`;
CREATE TABLE `admin` (
  `id_Admin` int(11) NOT NULL,
  `nama` varchar(50) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `no_Tlp` varchar(15) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `admin`
--

INSERT INTO `admin` (`id_Admin`, `nama`, `email`, `password`, `no_Tlp`) VALUES
(1, 'Admin HRD VIFFX', 'admin@viffx.com', '$2b$10$tzADhlnC6m9ATKPlBx50kOOPtF2w6k/XjvVRJ4qxJDY10QBee4sBy', '081234567890');

-- --------------------------------------------------------

--
-- Table structure for table `approval`
--

DROP TABLE IF EXISTS `approval`;
CREATE TABLE `approval` (
  `id_Approval` int(11) NOT NULL,
  `id_Admin` int(11) DEFAULT NULL,
  `id_Pengajuan_Izin` int(11) NOT NULL,
  `tanggal_Approval` date DEFAULT NULL,
  `status_Approval` enum('Menunggu','Disetujui','Ditolak') NOT NULL DEFAULT 'Menunggu'
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `jadwal`
--

DROP TABLE IF EXISTS `jadwal`;
CREATE TABLE `jadwal` (
  `id_Jadwal` int(11) NOT NULL,
  `id_Admin` int(11) NOT NULL,
  `jam_Masuk` time NOT NULL,
  `jam_Pulang` time NOT NULL,
  `titik_koordinat` varchar(100) NOT NULL DEFAULT '-7.958585, 112.637174'
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `jadwal`
--

INSERT INTO `jadwal` (`id_Jadwal`, `id_Admin`, `jam_Masuk`, `jam_Pulang`, `titik_koordinat`) VALUES
(1, 1, '08:30:00', '09:00:00', '-7.958785, 112.637325');

-- --------------------------------------------------------

--
-- Table structure for table `karyawan`
--

DROP TABLE IF EXISTS `karyawan`;
CREATE TABLE `karyawan` (
  `id_Karyawan` int(11) NOT NULL,
  `id_Admin` int(11) NOT NULL,
  `nama` varchar(50) NOT NULL,
  `jenis_Kelamin` enum('Pria','Wanita') NOT NULL DEFAULT 'Pria',
  `email` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `no_Tlp` varchar(15) NOT NULL,
  `jabatan` enum('FP','Asman','MM','CMM','BDM') NOT NULL DEFAULT 'FP',
  `foto_wajah` varchar(255) DEFAULT NULL,
  `data_wajah` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`data_wajah`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `pengajuan_izin`
--

DROP TABLE IF EXISTS `pengajuan_izin`;
CREATE TABLE `pengajuan_izin` (
  `id_Pengajuan_Izin` int(11) NOT NULL,
  `id_Karyawan` int(11) NOT NULL,
  `id_Presensi` int(11) DEFAULT NULL,
  `jenis_Izin` enum('Izin','Sakit','Terlambat','pulang_cepat') NOT NULL,
  `alasan` text NOT NULL,
  `tanggal_Pengajuan` date NOT NULL,
  `bukti_Surat` varchar(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `presensi`
--

DROP TABLE IF EXISTS `presensi`;
CREATE TABLE `presensi` (
  `id_Presensi` int(11) NOT NULL,
  `id_Karyawan` int(11) NOT NULL,
  `id_Jadwal` int(11) NOT NULL,
  `id_Admin` int(11) DEFAULT NULL,
  `koordinat_Gps_Masuk` varchar(100) DEFAULT NULL,
  `koordinat_Gps_Keluar` varchar(100) DEFAULT NULL,
  `keterangan` text DEFAULT NULL,
  `foto_Scan_Masuk` varchar(255) DEFAULT NULL,
  `foto_Scan_Keluar` varchar(255) DEFAULT NULL,
  `status` enum('Hadir','Izin','Sakit','Alpha') DEFAULT NULL,
  `alamat_Masuk` text DEFAULT NULL,
  `alamat_Keluar` text DEFAULT NULL,
  `tanggal` date NOT NULL,
  `jam_Masuk` time DEFAULT NULL,
  `jam_Keluar` time DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `admin`
--
ALTER TABLE `admin`
  ADD PRIMARY KEY (`id_Admin`),
  ADD UNIQUE KEY `email_UNIQUE` (`email`);

--
-- Indexes for table `approval`
--
ALTER TABLE `approval`
  ADD PRIMARY KEY (`id_Approval`),
  ADD KEY `fk_Approval_Admin1_idx` (`id_Admin`),
  ADD KEY `fk_Approval_Pengajuan_Izin1_idx` (`id_Pengajuan_Izin`);

--
-- Indexes for table `jadwal`
--
ALTER TABLE `jadwal`
  ADD PRIMARY KEY (`id_Jadwal`),
  ADD KEY `fk_Jadwal_Admin1_idx` (`id_Admin`);

--
-- Indexes for table `karyawan`
--
ALTER TABLE `karyawan`
  ADD PRIMARY KEY (`id_Karyawan`),
  ADD UNIQUE KEY `email_UNIQUE` (`email`),
  ADD UNIQUE KEY `no_Tlp_UNIQUE` (`no_Tlp`),
  ADD KEY `fk_Karyawan_Admin_idx` (`id_Admin`);

--
-- Indexes for table `pengajuan_izin`
--
ALTER TABLE `pengajuan_izin`
  ADD PRIMARY KEY (`id_Pengajuan_Izin`),
  ADD KEY `fk_Pengajuan_Izin_Karyawan1_idx` (`id_Karyawan`),
  ADD KEY `fk_Pengajuan_Izin_Presensi1_idx` (`id_Presensi`);

--
-- Indexes for table `presensi`
--
ALTER TABLE `presensi`
  ADD PRIMARY KEY (`id_Presensi`),
  ADD KEY `fk_Presensi_Karyawan1_idx` (`id_Karyawan`),
  ADD KEY `fk_Presensi_Jadwal1_idx` (`id_Jadwal`),
  ADD KEY `fk_Presensi_Admin1_idx` (`id_Admin`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `admin`
--
ALTER TABLE `admin`
  MODIFY `id_Admin` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `approval`
--
ALTER TABLE `approval`
  MODIFY `id_Approval` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `jadwal`
--
ALTER TABLE `jadwal`
  MODIFY `id_Jadwal` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `karyawan`
--
ALTER TABLE `karyawan`
  MODIFY `id_Karyawan` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `pengajuan_izin`
--
ALTER TABLE `pengajuan_izin`
  MODIFY `id_Pengajuan_Izin` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `presensi`
--
ALTER TABLE `presensi`
  MODIFY `id_Presensi` int(11) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `approval`
--
ALTER TABLE `approval`
  ADD CONSTRAINT `fk_Approval_Admin1` FOREIGN KEY (`id_Admin`) REFERENCES `admin` (`id_Admin`) ON DELETE NO ACTION ON UPDATE NO ACTION,
  ADD CONSTRAINT `fk_Approval_Pengajuan_Izin1` FOREIGN KEY (`id_Pengajuan_Izin`) REFERENCES `pengajuan_izin` (`id_Pengajuan_Izin`) ON DELETE NO ACTION ON UPDATE NO ACTION;

--
-- Constraints for table `jadwal`
--
ALTER TABLE `jadwal`
  ADD CONSTRAINT `fk_Jadwal_Admin1` FOREIGN KEY (`id_Admin`) REFERENCES `admin` (`id_Admin`) ON DELETE NO ACTION ON UPDATE NO ACTION;

--
-- Constraints for table `karyawan`
--
ALTER TABLE `karyawan`
  ADD CONSTRAINT `fk_Karyawan_Admin` FOREIGN KEY (`id_Admin`) REFERENCES `admin` (`id_Admin`) ON DELETE NO ACTION ON UPDATE NO ACTION;

--
-- Constraints for table `pengajuan_izin`
--
ALTER TABLE `pengajuan_izin`
  ADD CONSTRAINT `fk_Pengajuan_Izin_Karyawan1` FOREIGN KEY (`id_Karyawan`) REFERENCES `karyawan` (`id_Karyawan`) ON DELETE NO ACTION ON UPDATE NO ACTION,
  ADD CONSTRAINT `fk_Pengajuan_Izin_Presensi1` FOREIGN KEY (`id_Presensi`) REFERENCES `presensi` (`id_Presensi`) ON DELETE NO ACTION ON UPDATE NO ACTION;

--
-- Constraints for table `presensi`
--
ALTER TABLE `presensi`
  ADD CONSTRAINT `fk_Presensi_Admin1` FOREIGN KEY (`id_Admin`) REFERENCES `admin` (`id_Admin`) ON DELETE NO ACTION ON UPDATE NO ACTION,
  ADD CONSTRAINT `fk_Presensi_Jadwal1` FOREIGN KEY (`id_Jadwal`) REFERENCES `jadwal` (`id_Jadwal`) ON DELETE NO ACTION ON UPDATE NO ACTION,
  ADD CONSTRAINT `fk_Presensi_Karyawan1` FOREIGN KEY (`id_Karyawan`) REFERENCES `karyawan` (`id_Karyawan`) ON DELETE NO ACTION ON UPDATE NO ACTION;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
