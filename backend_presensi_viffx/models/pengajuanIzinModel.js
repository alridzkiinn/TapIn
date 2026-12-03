const db = require('../config/db');

const PengajuanIzinModel = {
    create: async ({ id_Karyawan, id_Presensi, jenis_Izin, alasan, tanggal_Pengajuan, bukti_Surat }) => {
        const [result] = await db.query(
            `INSERT INTO pengajuan_izin (id_Karyawan, id_Presensi, jenis_Izin, alasan, tanggal_Pengajuan, bukti_Surat) 
             VALUES (?, ?, ?, ?, ?, ?)`,
            [id_Karyawan, id_Presensi || null, jenis_Izin || 'Izin', alasan, tanggal_Pengajuan, bukti_Surat || '-']
        );
        return result.insertId;
    },
    findAllWithApproval: async () => {
        const [cols] = await db.query("SHOW COLUMNS FROM approval");
        const colNames = cols.map(c => c.Field);
        const fkApproval = colNames.includes('id_Pengajuan_Izin') ? 'id_Pengajuan_Izin' : 'id_Izin';

        await db.query(`
            INSERT INTO approval (${fkApproval}, status_Approval)
            SELECT pi.id_Pengajuan_Izin, 'Menunggu'
            FROM pengajuan_izin pi
            LEFT JOIN approval a ON pi.id_Pengajuan_Izin = a.${fkApproval}
            WHERE a.id_Approval IS NULL
        `);

        const [rows] = await db.query(
            `SELECT pi.*, k.nama, k.jabatan, k.jenis_Kelamin, k.foto_wajah, k.data_wajah, a.id_Approval, a.status_Approval, a.tanggal_Approval
             FROM pengajuan_izin pi
             JOIN karyawan k ON pi.id_Karyawan = k.id_Karyawan
             LEFT JOIN approval a ON pi.id_Pengajuan_Izin = a.${fkApproval}
             ORDER BY pi.id_Pengajuan_Izin DESC`
        );
        return rows;
    }
};

module.exports = PengajuanIzinModel;