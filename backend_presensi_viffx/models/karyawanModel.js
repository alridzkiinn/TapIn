const db = require('../config/db');

let bcrypt;
try {
    bcrypt = require('bcrypt');
} catch (_) {
    bcrypt = require('bcryptjs');
}

const KaryawanModel = {
    findAll: async () => {
        const [rows] = await db.query('SELECT * FROM karyawan ORDER BY id_Karyawan ASC');
        return rows;
    },
    getAll: async () => {
        const [rows] = await db.query('SELECT * FROM karyawan ORDER BY id_Karyawan ASC');
        return rows;
    },
    findById: async (id) => {
        const [rows] = await db.query('SELECT * FROM karyawan WHERE id_Karyawan = ?', [id]);
        return rows[0];
    },
    findByEmail: async (email) => {
        const [rows] = await db.query('SELECT * FROM karyawan WHERE email = ?', [email]);
        return rows[0];
    },
    findByPhone: async (no_Tlp) => {
        const [rows] = await db.query('SELECT * FROM karyawan WHERE no_Tlp = ?', [no_Tlp]);
        return rows[0];
    },
    create: async (data) => {
        let finalPassword = (data.password || '12345').toString().trim();
        if (!finalPassword.startsWith('$2')) {
            finalPassword = await bcrypt.hash(finalPassword, 10);
        }

        let validIdAdmin = data.id_Admin;
        const [adminRows] = await db.query('SELECT id_Admin FROM admin ORDER BY id_Admin ASC LIMIT 1');
        if (adminRows.length > 0) {
            const [cekAdmin] = await db.query('SELECT id_Admin FROM admin WHERE id_Admin = ?', [validIdAdmin]);
            if (cekAdmin.length === 0) {
                validIdAdmin = adminRows[0].id_Admin;
            }
        }

        let dataWajahJson = data.data_wajah !== undefined ? data.data_wajah : null;
        if (dataWajahJson !== null && typeof dataWajahJson === 'object') {
            dataWajahJson = JSON.stringify(dataWajahJson);
        }

        const [result] = await db.query(
            `INSERT INTO karyawan (id_Admin, nama, jenis_Kelamin, email, password, no_Tlp, jabatan, foto_wajah, data_wajah) 
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
                validIdAdmin,
                data.nama,
                data.jenis_Kelamin || 'Pria',
                data.email,
                finalPassword,
                data.no_Tlp || '-',
                data.jabatan || 'FP',
                data.foto_wajah || null,
                dataWajahJson
            ]
        );
        return result.insertId;
    },
    update: async (id_Karyawan, data) => {
        const current = await KaryawanModel.findById(id_Karyawan);
        if (!current) return;

        const namaFinal = data.nama || current.nama;
        const jkFinal = data.jenis_Kelamin || current.jenis_Kelamin || 'Pria';
        const emailFinal = data.email || current.email;
        const tlpFinal = data.no_Tlp || current.no_Tlp;
        const jabatanFinal = data.jabatan || current.jabatan || 'FP';

        const fotoWajahFinal = (data.foto_wajah !== undefined && data.foto_wajah !== null)
            ? data.foto_wajah
            : (current.foto_wajah || current.foto_Wajah || null);

        let dataWajahFinal = (data.data_wajah !== undefined && data.data_wajah !== null)
            ? data.data_wajah
            : (current.data_wajah || current.data_Wajah || null);

        if (dataWajahFinal !== null && typeof dataWajahFinal === 'object') {
            dataWajahFinal = JSON.stringify(dataWajahFinal);
        }

        if (data.password && data.password.toString().trim() !== '') {
            let passBaru = data.password.toString().trim();
            if (!passBaru.startsWith('$2')) {
                passBaru = await bcrypt.hash(passBaru, 10);
            }
            await db.query(
                `UPDATE karyawan 
                 SET nama = ?, jenis_Kelamin = ?, email = ?, password = ?, no_Tlp = ?, jabatan = ?, foto_wajah = ?, data_wajah = ? 
                 WHERE id_Karyawan = ?`,
                [namaFinal, jkFinal, emailFinal, passBaru, tlpFinal, jabatanFinal, fotoWajahFinal, dataWajahFinal, id_Karyawan]
            );
        } else {
            await db.query(
                `UPDATE karyawan 
                 SET nama = ?, jenis_Kelamin = ?, email = ?, no_Tlp = ?, jabatan = ?, foto_wajah = ?, data_wajah = ? 
                 WHERE id_Karyawan = ?`,
                [namaFinal, jkFinal, emailFinal, tlpFinal, jabatanFinal, fotoWajahFinal, dataWajahFinal, id_Karyawan]
            );
        }
    },
    updatePassword: async (id_Karyawan, passwordBaru) => {
        let finalPassword = passwordBaru.toString().trim();
        if (!finalPassword.startsWith('$2')) {
            finalPassword = await bcrypt.hash(finalPassword, 10);
        }
        await db.query('UPDATE karyawan SET password = ? WHERE id_Karyawan = ?', [finalPassword, id_Karyawan]);
    },
    resetWajah: async (id_Karyawan) => {
        await db.query(
            'UPDATE karyawan SET foto_wajah = NULL, data_wajah = NULL WHERE id_Karyawan = ?',
            [id_Karyawan]
        );
    },
    delete: async (id_Karyawan) => {
        try {
            await db.query(
                `DELETE FROM approval 
                 WHERE id_Pengajuan_Izin IN (
                     SELECT id_Pengajuan_Izin FROM (
                         SELECT id_Pengajuan_Izin FROM pengajuan_izin WHERE id_Karyawan = ?
                     ) AS temp_izin
                 )`,
                [id_Karyawan]
            );
        } catch (_) {}

        await db.query('DELETE FROM pengajuan_izin WHERE id_Karyawan = ?', [id_Karyawan]);
        await db.query('DELETE FROM presensi WHERE id_Karyawan = ?', [id_Karyawan]);
        await db.query('DELETE FROM karyawan WHERE id_Karyawan = ?', [id_Karyawan]);
    }
};

module.exports = KaryawanModel;