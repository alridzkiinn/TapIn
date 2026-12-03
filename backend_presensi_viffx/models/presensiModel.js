const db = require('../config/db');

const getTodayDateStr = () =>
    new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Jakarta' });

const isAkhirPekan = (tanggalStr) => {
    const [y, m, d] = String(tanggalStr || '').slice(0, 10).split('-').map(Number);
    if (!y || !m || !d) return false;
    const hari = new Date(Date.UTC(y, m - 1, d)).getUTCDay();
    return hari === 0 || hari === 6;
};

const PresensiModel = {
    createInitialRecord: async ({ id_Karyawan, id_Jadwal, id_Admin, tanggal }) => {
        const tgl = tanggal || getTodayDateStr();

        if (isAkhirPekan(tgl)) return null;

        const [cek] = await db.query(
            'SELECT id_Presensi FROM presensi WHERE id_Karyawan = ? AND tanggal = ?',
            [id_Karyawan, tgl]
        );
        if (cek.length > 0) return cek[0].id_Presensi;

        const [result] = await db.query(
            `INSERT INTO presensi 
             (id_Karyawan, id_Jadwal, id_Admin, tanggal, koordinat_Gps_Masuk, koordinat_Gps_Keluar, keterangan, foto_Scan_Masuk, foto_Scan_Keluar, status, alamat_Masuk, alamat_Keluar, jam_Masuk, jam_Keluar) 
             VALUES (?, ?, ?, ?, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL)`,
            [id_Karyawan, id_Jadwal || 1, id_Admin || 1, tgl]
        );
        return result.insertId;
    },

    syncDailyAttendanceSlots: async () => {
        try {
            const today = getTodayDateStr();

            await db.query(
                `UPDATE presensi 
                 SET status = 'Alpha', keterangan = 'Alpha (Tidak Melakukan Presensi)' 
                 WHERE tanggal < ? 
                   AND DAYOFWEEK(tanggal) NOT IN (1, 7)
                   AND jam_Masuk IS NULL AND (status IS NULL OR status = '')`,
                [today]
            );

            if (!isAkhirPekan(today)) {
                const [jadwalRows] = await db.query('SELECT id_Jadwal, id_Admin FROM jadwal ORDER BY id_Jadwal ASC LIMIT 1');
                const idJadwalDefault = jadwalRows.length > 0 ? jadwalRows[0].id_Jadwal : 1;
                const idAdminDefault = (jadwalRows.length > 0 && jadwalRows[0].id_Admin) ? jadwalRows[0].id_Admin : 1;

                await db.query(
                    `INSERT INTO presensi (id_Karyawan, id_Jadwal, id_Admin, tanggal)
                     SELECT k.id_Karyawan, ?, COALESCE(NULLIF(k.id_Admin, 0), ?), ?
                     FROM karyawan k
                     LEFT JOIN presensi p ON k.id_Karyawan = p.id_Karyawan AND p.tanggal = ?
                     WHERE p.id_Presensi IS NULL
                     ORDER BY k.id_Karyawan ASC`,
                    [idJadwalDefault, idAdminDefault, today, today]
                );
            }
        } catch (err) {
            console.error('Info syncDailyAttendanceSlots:', err.message);
        }
    },

    findByKaryawanAndDate: async (id_Karyawan, tanggal) => {
        const [rows] = await db.query(
            'SELECT * FROM presensi WHERE id_Karyawan = ? AND tanggal = ?',
            [id_Karyawan, tanggal]
        );
        return rows[0];
    },

    create: async ({ id_Karyawan, id_Jadwal, id_Admin, foto_Scan_Masuk, koordinat_Gps, alamat, tanggal, jam_Masuk, status, keterangan }) => {
        const [result] = await db.query(
            `INSERT INTO presensi 
             (id_Karyawan, id_Jadwal, id_Admin, foto_Scan_Masuk, koordinat_Gps_Masuk, alamat_Masuk, tanggal, jam_Masuk, status, keterangan) 
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [id_Karyawan, id_Jadwal || 1, id_Admin || null, foto_Scan_Masuk, koordinat_Gps, alamat, tanggal, jam_Masuk, status, keterangan]
        );
        return result.insertId;
    },

    updateMasuk: async (id_Presensi, { id_Jadwal, foto_Scan_Masuk, koordinat_Gps, alamat, jam_Masuk, status, keterangan }) => {
        await db.query(
            `UPDATE presensi 
             SET id_Jadwal = ?, foto_Scan_Masuk = ?, koordinat_Gps_Masuk = ?, alamat_Masuk = ?, jam_Masuk = ?, status = ?, keterangan = ?
             WHERE id_Presensi = ?`,
            [id_Jadwal || 1, foto_Scan_Masuk, koordinat_Gps, alamat, jam_Masuk, status, keterangan, id_Presensi]
        );
    },

    updatePulang: async (id_Presensi, { jam_Keluar, foto_Scan_Keluar, koordinat_Gps_Keluar, alamat_Keluar, keterangan }) => {
        await db.query(
            `UPDATE presensi 
             SET jam_Keluar = ?, foto_Scan_Keluar = ?, koordinat_Gps_Keluar = ?, alamat_Keluar = ?, keterangan = ? 
             WHERE id_Presensi = ?`,
            [jam_Keluar, foto_Scan_Keluar, koordinat_Gps_Keluar, alamat_Keluar, keterangan, id_Presensi]
        );
    },

    findByKaryawan: async (id_Karyawan) => {
        await PresensiModel.syncDailyAttendanceSlots();
        const [rows] = await db.query(
            'SELECT * FROM presensi WHERE id_Karyawan = ? ORDER BY tanggal DESC, id_Presensi DESC',
            [id_Karyawan]
        );
        return rows;
    },

    findAllWithKaryawan: async () => {
        await PresensiModel.syncDailyAttendanceSlots();
        const [rows] = await db.query(
            `SELECT p.*, k.nama, k.jabatan, k.jenis_Kelamin, k.foto_wajah, k.data_wajah 
             FROM presensi p 
             JOIN karyawan k ON p.id_Karyawan = k.id_Karyawan 
             ORDER BY p.tanggal DESC, p.jam_Masuk DESC, p.id_Presensi DESC`
        );
        return rows;
    }
};

module.exports = PresensiModel;