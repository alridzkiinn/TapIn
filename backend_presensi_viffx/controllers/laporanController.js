const PresensiModel = require('../models/presensiModel');
const KaryawanModel = require('../models/karyawanModel');
const JadwalModel = require('../models/jadwalModel');

exports.getRekapLaporan = async (req, res) => {
    try {
        const [presensi, karyawan, jadwal] = await Promise.all([
            PresensiModel.findAllWithKaryawan(),
            KaryawanModel.findAll(),
            JadwalModel.getMasterJadwal()
        ]);

        res.json({
            total_karyawan: karyawan.length,
            total_presensi: presensi.length,
            jadwal_sop: jadwal[0] || { jam_Masuk: '08:30:00', jam_Pulang: '17:00:00' },
            data: presensi
        });
    } catch (error) {
        res.status(500).json({ message: 'Gagal memuat rekap laporan', error: error.message });
    }
};