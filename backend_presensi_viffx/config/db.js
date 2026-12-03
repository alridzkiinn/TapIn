const mysql = require('mysql2');
require('dotenv').config();

const pool = mysql.createPool({
    host: process.env.DB_HOST || 'localhost',
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'presensi_viffx',
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    dateStrings: true
});

const promisePool = pool.promise();

pool.getConnection((err, connection) => {
    if (err) {
        console.error('❌ Gagal terhubung ke Database MySQL:', err.message);
    } else {
        console.log('✅ Berhasil terhubung ke Database MySQL XAMPP (presensi_viffx)!');
        connection.release();
    }
});

module.exports = promisePool;