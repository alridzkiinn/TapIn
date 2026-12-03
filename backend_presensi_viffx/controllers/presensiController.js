const fs = require('fs');
const path = require('path');
const db = require('../config/db');
const PresensiModel = require('../models/presensiModel');
const JadwalModel = require('../models/jadwalModel');
const KaryawanModel = require('../models/karyawanModel');
const PengajuanIzinModel = require('../models/pengajuanIzinModel');
const ApprovalModel = require('../models/approvalModel');
const {
    extractFaceDescriptor,
    verifyFaceWithMysqlPython,
    parseDataWajahJson
} = require('../utils/faceRecognition');

const KANTOR_LAT = -7.958585;
const KANTOR_LON = 112.637174;
const MAKS_RADIUS_METER = 150;

const hapusFileScanGagal = (relPath) => {
    if (!relPath) return;
    try {
        const fullPath = path.isAbsolute(relPath)
            ? relPath
            : path.join(__dirname, '..', relPath);
        if (fs.existsSync(fullPath)) {
            fs.unlinkSync(fullPath);
        }
    } catch (_) {}
};

const getTanggalWIB = () =>
    new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Jakarta' });

const getWaktuWIB = () =>
    new Date().toLocaleTimeString('en-GB', { timeZone: 'Asia/Jakarta' });

const isAkhirPekan = (tanggalStr) => {
    const [y, m, d] = String(tanggalStr || '').slice(0, 10).split('-').map(Number);
    if (!y || !m || !d) return false;
    const hari = new Date(Date.UTC(y, m - 1, d)).getUTCDay();
    return hari === 0 || hari === 6;
};

const isHariLibur = (tanggalKiriman) =>
    isAkhirPekan(tanggalKiriman) || isAkhirPekan(getTanggalWIB());

const timeToSeconds = (timeStr) => {
    if (!timeStr) return 0;
    const parts = timeStr.toString().split(':').map(Number);
    return (parts[0] || 0) * 3600 + (parts[1] || 0) * 60 + (parts[2] || 0);
};

const hitungJarakMeter = (lat1, lon1, lat2, lon2) => {
    const toRad = (val) => (val * Math.PI) / 180;
    const R = 6371000;
    const dLat = toRad(lat2 - lat1);
    const dLon = toRad(lon2 - lon1);
    const a =
        Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) *
        Math.sin(dLon / 2) * Math.sin(dLon / 2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return Math.round(R * c);
};

const parseKoordinatKantor = (rawKoord) => {
    if (rawKoord) {
        const parts = rawKoord.toString().split(',');
        if (parts.length === 2) {
            const lat = parseFloat(parts[0].trim());
            const lon = parseFloat(parts[1].trim());
            if (!isNaN(lat) && !isNaN(lon) && lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180) {
                return { lat, lon, radius: MAKS_RADIUS_METER };
            }
        }
    }
    return { lat: KANTOR_LAT, lon: KANTOR_LON, radius: MAKS_RADIUS_METER };
};

const cekLokasiKantor = (koordinat_Gps, alamat, kantorRef) => {
    if (!koordinat_Gps || !koordinat_Gps.includes(',')) return { diKantor: false, jarak: 99999 };
    const [latStr, lonStr] = koordinat_Gps.split(',');
    const lat = parseFloat(latStr.trim());
    const lon = parseFloat(lonStr.trim());
    if (isNaN(lat) || isNaN(lon)) return { diKantor: false, jarak: 99999 };

    const targetLat = (kantorRef && kantorRef.lat != null) ? kantorRef.lat : KANTOR_LAT;
    const targetLon = (kantorRef && kantorRef.lon != null) ? kantorRef.lon : KANTOR_LON;
    const maksRadius = (kantorRef && kantorRef.radius != null) ? kantorRef.radius : MAKS_RADIUS_METER;

    const jarak = hitungJarakMeter(lat, lon, targetLat, targetLon);

    return {
        diKantor: jarak <= maksRadius,
        jarak
    };
};

exports.presensiMasuk = async (req, res) => {
    const { id_Karyawan, koordinat_Gps, alamat, tanggal, jam_Masuk, alasan_terlambat } = req.body;
    const foto_Scan_Masuk = req.file ? req.file.path.replace(/\\/g, '/') : null;

    try {
        if (isHariLibur(tanggal)) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: 'Presensi ditolak: Jadwal kantor hanya berlaku hari Senin s/d Jumat (Sabtu & Minggu libur).'
            });
        }

        if (!req.file || !foto_Scan_Masuk) {
            return res.status(400).json({ message: 'Foto scan wajah masuk wajib diambil!' });
        }

        const karyawan = await KaryawanModel.findById(id_Karyawan);
        if (!karyawan) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(404).json({ message: 'Data akun karyawan tidak ditemukan!' });
        }

        const jadwalRows = await JadwalModel.getMasterJadwal();
        const jadwalAktif = jadwalRows.length > 0 ? jadwalRows[0] : {
            id_Jadwal: 1,
            jam_Masuk: '08:30:00',
            jam_Pulang: '17:00:00',
            titik_koordinat: `${KANTOR_LAT}, ${KANTOR_LON}`
        };

        const batasJamMasuk = jadwalAktif.jam_Masuk || '08:30:00';
        const batasJamPulang = jadwalAktif.jam_Pulang || '17:00:00';
        const waktuMasukStr = (jam_Masuk && jam_Masuk.toString().trim() !== '')
            ? jam_Masuk.toString().trim()
            : getWaktuWIB();

        if (timeToSeconds(waktuMasukStr) > timeToSeconds(batasJamPulang) || timeToSeconds(getWaktuWIB()) > timeToSeconds(batasJamPulang)) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: `Presensi Masuk Ditolak! Jam operasional kantor telah berakhir (${batasJamPulang}). Anda tidak dapat melakukan presensi masuk pada pukul ${waktuMasukStr}.`
            });
        }

        const dataMasterWajah = parseDataWajahJson(
            karyawan.data_wajah || karyawan.data_Wajah,
            karyawan.foto_wajah || karyawan.foto_Wajah
        );

        if (dataMasterWajah.path && !dataMasterWajah.descriptor) {
            try {
                const descMasterLama = await extractFaceDescriptor(dataMasterWajah.path);
                if (descMasterLama) {
                    await db.query(
                        'UPDATE karyawan SET data_wajah = ? WHERE id_Karyawan = ?',
                        [JSON.stringify(descMasterLama), id_Karyawan]
                    );
                }
            } catch (_) {}
        }

        const hasilVerifikasi = await verifyFaceWithMysqlPython(id_Karyawan, foto_Scan_Masuk);

        if (!hasilVerifikasi || !hasilVerifikasi.success) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: `Presensi Masuk Ditolak: ${hasilVerifikasi ? hasilVerifikasi.error : 'Wajah tidak terdeteksi pada foto kamera!'}`
            });
        }

        const BATAS_TOLERANSI_WAJAH = 0.55;
        if (!hasilVerifikasi.match || hasilVerifikasi.distance > BATAS_TOLERANSI_WAJAH) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: `Presensi Masuk Ditolak: Wajah tidak cocok dengan data wajah akun ${karyawan.nama}!. Dilarang menggunakan foto orang lain!`
            });
        }

        const jabatan = (karyawan.jabatan || 'FP').trim();
        const isWajibKantor = (jabatan === 'FP' || jabatan === 'Asman');

        const kantorAktif = parseKoordinatKantor(jadwalAktif.titik_koordinat || jadwalAktif.titik_Koordinat);
        const infoLokasi = cekLokasiKantor(koordinat_Gps, alamat, kantorAktif);
        if (isWajibKantor && !infoLokasi.diKantor) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: `Presensi Masuk Ditolak! Jabatan ${jabatan} wajib melakukan absen di lokasi kantor PT VIF Malang (Jarak Anda saat ini ~${infoLokasi.jarak} meter dari kantor).`
            });
        }

        const cekAbsen = await PresensiModel.findByKaryawanAndDate(id_Karyawan, tanggal);

        const [cekIzinHariIni] = await db.query(
            `SELECT pi.*, a.status_Approval 
             FROM pengajuan_izin pi
             LEFT JOIN approval a ON pi.id_Pengajuan_Izin = a.id_Pengajuan_Izin
             WHERE pi.id_Karyawan = ? AND pi.tanggal_Pengajuan = ? 
               AND LOWER(pi.jenis_Izin) IN ('izin', 'sakit')
               AND (a.status_Approval IS NULL OR a.status_Approval != 'Ditolak')`,
            [id_Karyawan, tanggal]
        );

        const statusAbsenLower = (cekAbsen && cekAbsen.status) ? cekAbsen.status.toString().toLowerCase().trim() : '';
        if (cekIzinHariIni.length > 0 || statusAbsenLower === 'izin' || statusAbsenLower === 'sakit') {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: 'Anda tidak bisa melakukan scan masuk karena anda telah melakukan pengajuan izin untuk tidak masuk hari ini'
            });
        }

        if (cekAbsen && cekAbsen.jam_Masuk !== null && cekAbsen.jam_Masuk.toString().trim() !== '') {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({ message: 'Anda sudah melakukan presensi masuk hari ini!' });
        }

        const isTerlambat = timeToSeconds(waktuMasukStr) > timeToSeconds(batasJamMasuk);

        if (!isWajibKantor && isTerlambat) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: `Presensi Masuk Ditolak! Jabatan ${jabatan} wajib melakukan scan masuk sebelum batas jam masuk kantor (${batasJamMasuk}).`
            });
        }

        if (isWajibKantor && isTerlambat && (!alasan_terlambat || alasan_terlambat.trim() === '')) {
            hapusFileScanGagal(foto_Scan_Masuk);
            return res.status(400).json({
                message: `Jam masuk kantor adalah ${batasJamMasuk}. Jabatan ${jabatan} wajib mengisi alasan keterlambatan untuk diajukan ke Admin!`
            });
        }

        const statusKehadiran = 'Hadir';
        const keterangan = isTerlambat
            ? `Terlambat (${jam_Masuk}): ${alasan_terlambat.trim()} [Menunggu Approval Admin]`
            : `Hadir Tepat Waktu (${jam_Masuk})`;

        let idPresensiAktif;
        if (cekAbsen) {
            idPresensiAktif = cekAbsen.id_Presensi;
            await PresensiModel.updateMasuk(idPresensiAktif, {
                id_Jadwal: jadwalAktif.id_Jadwal,
                foto_Scan_Masuk,
                koordinat_Gps,
                alamat,
                jam_Masuk,
                status: statusKehadiran,
                keterangan
            });
        } else {
            idPresensiAktif = await PresensiModel.create({
                id_Karyawan,
                id_Jadwal: jadwalAktif.id_Jadwal,
                foto_Scan_Masuk,
                koordinat_Gps,
                alamat,
                tanggal,
                jam_Masuk,
                status: statusKehadiran,
                keterangan
            });
        }

        if (isWajibKantor && isTerlambat) {
            const id_Pengajuan_Izin = await PengajuanIzinModel.create({
                id_Karyawan,
                id_Presensi: idPresensiAktif,
                jenis_Izin: 'terlambat',
                alasan: alasan_terlambat.trim(),
                tanggal_Pengajuan: tanggal,
                bukti_Surat: foto_Scan_Masuk
            });
            await ApprovalModel.createInitial(id_Pengajuan_Izin);
        }

        res.status(201).json({
            message: isTerlambat
                ? `Presensi Masuk Tercatat (${jam_Masuk}). Alasan keterlambatan telah dikirim untuk Approval Admin!`
                : `Presensi Masuk Berhasil! (${keterangan})`,
            status: statusKehadiran
        });
    } catch (error) {
        hapusFileScanGagal(foto_Scan_Masuk);
        console.error('ERROR PRESENSI MASUK:', error);
        res.status(500).json({
            message: `Gagal mencatat presensi masuk: ${error.message}`,
            error: error.message
        });
    }
};

exports.presensiPulang = async (req, res) => {
    const { id_Karyawan, tanggal, jam_Keluar, keterangan, koordinat_Gps, alamat } = req.body;
    const foto_Scan_Keluar = req.file ? req.file.path.replace(/\\/g, '/') : null;

    try {
        if (isHariLibur(tanggal)) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: 'Presensi pulang ditolak: Jadwal kantor hanya berlaku hari Senin s/d Jumat (Sabtu & Minggu libur).'
            });
        }

        if (!req.file || !foto_Scan_Keluar) {
            return res.status(400).json({ message: 'Foto scan wajah keluar wajib diambil!' });
        }

        const karyawan = await KaryawanModel.findById(id_Karyawan);
        if (!karyawan) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(404).json({ message: 'Data akun karyawan tidak ditemukan!' });
        }

        const hasilVerifikasi = await verifyFaceWithMysqlPython(id_Karyawan, foto_Scan_Keluar);

        if (!hasilVerifikasi || !hasilVerifikasi.success) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: `Presensi Pulang Ditolak: ${hasilVerifikasi ? hasilVerifikasi.error : 'Wajah tidak terdeteksi pada foto kamera keluar!'}`
            });
        }

        const BATAS_TOLERANSI_WAJAH = 0.55;
        if (!hasilVerifikasi.match || hasilVerifikasi.distance > BATAS_TOLERANSI_WAJAH) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: `Presensi Pulang Ditolak: Wajah saat scan keluar tidak cocok dengan data wajah akun ${karyawan.nama}!. Dilarang menggunakan foto orang lain!`
            });
        }

        const jabatan = (karyawan.jabatan || 'FP').trim();
        const isWajibKantor = (jabatan === 'FP' || jabatan === 'Asman');

        const kantorAktif = parseKoordinatKantor(jadwalAktif.titik_koordinat || jadwalAktif.titik_Koordinat);
        const infoLokasi = cekLokasiKantor(koordinat_Gps, alamat, kantorAktif);
        if (isWajibKantor && !infoLokasi.diKantor) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: `Presensi Pulang Ditolak! Jabatan ${jabatan} wajib melakukan scan keluar di lokasi kantor PT VIF Malang (Jarak Anda saat ini ~${infoLokasi.jarak} meter dari kantor).`
            });
        }

        const cekAbsen = await PresensiModel.findByKaryawanAndDate(id_Karyawan, tanggal);

        const [cekIzinPulang] = await db.query(
            `SELECT pi.*, a.status_Approval 
             FROM pengajuan_izin pi
             LEFT JOIN approval a ON pi.id_Pengajuan_Izin = a.id_Pengajuan_Izin
             WHERE pi.id_Karyawan = ? AND pi.tanggal_Pengajuan = ? 
               AND LOWER(pi.jenis_Izin) IN ('izin', 'sakit')
               AND (a.status_Approval IS NULL OR a.status_Approval != 'Ditolak')`,
            [id_Karyawan, tanggal]
        );

        const statusAbsenPulang = (cekAbsen && cekAbsen.status) ? cekAbsen.status.toString().toLowerCase().trim() : '';
        if (cekIzinPulang.length > 0 || statusAbsenPulang === 'izin' || statusAbsenPulang === 'sakit') {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: 'Anda tidak bisa melakukan scan keluar karena anda telah melakukan pengajuan izin untuk tidak masuk hari ini'
            });
        }

        if (!cekAbsen || !cekAbsen.jam_Masuk || cekAbsen.jam_Masuk.toString().trim() === '') {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: 'Presensi pulang ditolak: Anda belum melakukan presensi masuk hari ini!'
            });
        }

        if (cekAbsen.jam_Keluar && cekAbsen.jam_Keluar.toString().trim() !== '') {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: 'Anda sudah melakukan presensi pulang hari ini!'
            });
        }

        const batasJamPulang = jadwalAktif.jam_Pulang || '17:00:00';

        const detikKeluar = timeToSeconds(jam_Keluar);
        const detikSOPPulang = timeToSeconds(batasJamPulang);
        const selisihDetik = detikKeluar - detikSOPPulang;

        const isPulangAwal = selisihDetik < 0;
        const isLembur = !isWajibKantor && selisihDetik >= 3600;

        if (!isWajibKantor && isPulangAwal) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: `Presensi Pulang Ditolak! Jabatan ${jabatan} wajib melakukan scan keluar setelah jam pulang kantor (${batasJamPulang}).`
            });
        }

        if (isWajibKantor && isPulangAwal && (!keterangan || keterangan.trim() === '')) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: `Jam pulang kantor adalah ${batasJamPulang}. Jabatan ${jabatan} wajib mengisi alasan pulang cepat untuk diajukan ke Admin!`
            });
        }

        if (isLembur && (!keterangan || keterangan.trim() === '')) {
            hapusFileScanGagal(foto_Scan_Keluar);
            return res.status(400).json({
                message: `Waktu keluar Anda melewati lebih dari 1 jam dari jam pulang kantor (${batasJamPulang}). Wajib mengisi form keterangan lembur!`
            });
        }

        const ketMasukDasar = (cekAbsen.keterangan || '').split(' | ')[0];

        let ketPulang = `Pulang Normal (${jam_Keluar})`;
        let butuhApprovalPulangCepat = false;

        if (selisihDetik < 0) {
            const alasanBersih = (keterangan || 'Keperluan mendadak').trim();
            ketPulang = `pulang_cepat (${jam_Keluar}): ${alasanBersih} [Menunggu Approval Admin]`;
            butuhApprovalPulangCepat = true;
        } else if (selisihDetik >= 3600) {
            const alasanLembur = (keterangan || 'Lembur operasional kantor').trim();
            ketPulang = `Lembur (${jam_Keluar}): ${alasanLembur}`;
        }

        const ketAkhir = `${ketMasukDasar} | ${ketPulang}`;

        await PresensiModel.updatePulang(cekAbsen.id_Presensi, {
            jam_Keluar,
            foto_Scan_Keluar,
            koordinat_Gps_Keluar: koordinat_Gps || null,
            alamat_Keluar: alamat || null,
            keterangan: ketAkhir
        });

        if (isWajibKantor && butuhApprovalPulangCepat) {
            const id_Pengajuan_Izin = await PengajuanIzinModel.create({
                id_Karyawan,
                id_Presensi: cekAbsen.id_Presensi,
                jenis_Izin: 'pulang_cepat',
                alasan: (keterangan || 'Keperluan mendadak').trim(),
                tanggal_Pengajuan: tanggal,
                bukti_Surat: foto_Scan_Keluar
            });
            await ApprovalModel.createInitial(id_Pengajuan_Izin);
        }

        res.json({
            message: (isWajibKantor && isPulangAwal)
                ? `Presensi Pulang Cepat tercatat (${jam_Keluar}). Alasan pulang cepat telah dikirim untuk Approval Admin!`
                : isLembur
                    ? `Presensi Pulang (Kategori Lembur) berhasil dicatat pada pukul ${jam_Keluar}!`
                    : `Presensi Pulang berhasil dicatat pada pukul ${jam_Keluar}!`,
            kategori_pulang: isLembur ? 'Lembur' : isPulangAwal ? 'pulang_cepat' : 'Pulang Normal',
            butuh_approval: (isWajibKantor && butuhApprovalPulangCepat)
        });
    } catch (error) {
        hapusFileScanGagal(foto_Scan_Keluar);
        console.error('ERROR PRESENSI PULANG:', error);
        res.status(500).json({
            message: `Gagal mencatat presensi pulang: ${error.message}`,
            error: error.message
        });
    }
};

exports.getRiwayatKaryawan = async (req, res) => {
    const { id_Karyawan } = req.params;
    try {
        const rows = await PresensiModel.findByKaryawan(id_Karyawan);
        res.json({ data: rows });
    } catch (error) {
        res.status(500).json({ message: 'Gagal mengambil riwayat presensi', error: error.message });
    }
};

exports.getAllPresensi = async (req, res) => {
    try {
        const rows = await PresensiModel.findAllWithKaryawan();
        res.json({ data: rows });
    } catch (error) {
        res.status(500).json({ message: 'Gagal mengambil rekap presensi', error: error.message });
    }
};