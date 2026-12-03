const db = require('../config/db');

const KOORDINAT_DEFAULT = '-7.958585, 112.637174';

const JadwalModel = {
    getMasterJadwal: async () => {
        let [rows] = await db.query('SELECT * FROM jadwal ORDER BY id_Jadwal ASC LIMIT 1');
        if (rows.length === 0) {
            await db.query(
                "INSERT INTO jadwal (id_Admin, jam_Masuk, jam_Pulang, titik_koordinat) VALUES (1, '08:30:00', '17:00:00', ?)",
                [KOORDINAT_DEFAULT]
            );
            [rows] = await db.query('SELECT * FROM jadwal ORDER BY id_Jadwal ASC LIMIT 1');
        }
        return rows;
    },
    updateMasterJadwal: async (id, { id_Admin, jam_Masuk, jam_Pulang, titik_koordinat }) => {
        await db.query(
            `UPDATE jadwal
             SET id_Admin = ?, jam_Masuk = ?, jam_Pulang = ?,
                 titik_koordinat = COALESCE(?, titik_koordinat)
             WHERE id_Jadwal = ?`,
            [id_Admin || 1, jam_Masuk, jam_Pulang, titik_koordinat || null, id]
        );
    }
};

module.exports = JadwalModel;