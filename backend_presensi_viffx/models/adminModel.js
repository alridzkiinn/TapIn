const db = require('../config/db');

const AdminModel = {
    findByEmail: async (email) => {
        const [rows] = await db.query('SELECT * FROM admin WHERE email = ?', [email]);
        return rows[0];
    },
    create: async ({ nama, email, password, no_Tlp }) => {
        const [result] = await db.query(
            'INSERT INTO admin (nama, email, password, no_Tlp) VALUES (?, ?, ?, ?)',
            [nama, email, password, no_Tlp]
        );
        return result.insertId;
    }
};

module.exports = AdminModel;