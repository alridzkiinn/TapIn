const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const AdminModel = require('../models/adminModel');
const KaryawanModel = require('../models/karyawanModel');

const JWT_SECRET = process.env.JWT_SECRET || 'viffx_malang_secret_key_2026';

exports.login = async (req, res) => {
    const { email, password } = req.body;
    try {
        const admin = await AdminModel.findByEmail(email);
        if (admin) {
            const isMatch = await bcrypt.compare(password, admin.password);
            if (!isMatch) {
                return res.status(401).json({ message: 'Password yang Anda masukkan salah!' });
            }
            const token = jwt.sign(
                { id: admin.id_Admin, role: 'Admin', email: admin.email },
                JWT_SECRET,
                { expiresIn: '1d' }
            );
            return res.json({ message: 'Login Admin Berhasil', role: 'Admin', token, data: admin });
        }

        const karyawan = await KaryawanModel.findByEmail(email);
        if (karyawan) {
            const isMatch = await bcrypt.compare(password, karyawan.password);
            if (!isMatch) {
                return res.status(401).json({ message: 'Password yang Anda masukkan salah!' });
            }
            const token = jwt.sign(
                { id: karyawan.id_Karyawan, role: 'Karyawan', email: karyawan.email, jabatan: karyawan.jabatan },
                JWT_SECRET,
                { expiresIn: '1d' }
            );
            return res.json({ message: 'Login Karyawan Berhasil', role: 'Karyawan', token, data: karyawan });
        }

        return res.status(401).json({ message: 'Email tidak terdaftar di dalam sistem!' });
    } catch (error) {
        res.status(500).json({ message: 'Terjadi kesalahan pada server', error: error.message });
    }
};

exports.registerAdmin = async (req, res) => {
    const { nama, email, password, no_Tlp } = req.body;
    try {
        const existing = await AdminModel.findByEmail(email);
        if (existing) {
            return res.status(400).json({ message: 'Email Admin sudah terdaftar!' });
        }
        const hashedPassword = await bcrypt.hash(password, 10);
        const insertId = await AdminModel.create({ nama, email, password: hashedPassword, no_Tlp });
        res.status(201).json({ message: 'Akun Admin berhasil dibuat!', id_Admin: insertId });
    } catch (error) {
        res.status(500).json({ message: 'Gagal membuat akun Admin', error: error.message });
    }
};