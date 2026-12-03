const db = require('../config/db');

const getApprovalFkColumn = async () => {
    const [cols] = await db.query("SHOW COLUMNS FROM approval");
    const colNames = cols.map(c => c.Field);
    return colNames.includes('id_Pengajuan_Izin') ? 'id_Pengajuan_Izin' : 'id_Izin';
};

const ApprovalModel = {
    createInitial: async (id_Pengajuan_Izin) => {
        if (!id_Pengajuan_Izin) return;
        const fkCol = await getApprovalFkColumn();
        await db.query(
            `INSERT INTO approval (${fkCol}, status_Approval) VALUES (?, 'Menunggu')`,
            [id_Pengajuan_Izin]
        );
    },
    updateStatus: async (id_Approval, { id_Admin, status_Approval, tanggal_Approval }) => {
        await db.query(
            `UPDATE approval 
             SET id_Admin = ?, status_Approval = ?, tanggal_Approval = ? 
             WHERE id_Approval = ?`,
            [id_Admin || 1, status_Approval, tanggal_Approval, id_Approval]
        );
    },
    findDetailById: async (id_Approval) => {
        const fkCol = await getApprovalFkColumn();
        const [rows] = await db.query(
            `SELECT a.*, pi.id_Pengajuan_Izin, pi.id_Karyawan, pi.id_Presensi, pi.jenis_Izin, pi.alasan, pi.tanggal_Pengajuan, pi.bukti_Surat 
             FROM approval a 
             JOIN pengajuan_izin pi ON a.${fkCol} = pi.id_Pengajuan_Izin 
             WHERE a.id_Approval = ?`,
            [id_Approval]
        );
        return rows[0];
    }
};

module.exports = ApprovalModel;