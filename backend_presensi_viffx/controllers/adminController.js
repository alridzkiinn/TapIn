const KaryawanModel = require('../models/karyawanModel');
const JadwalModel = require('../models/jadwalModel');
const PresensiModel = require('../models/presensiModel');
const { extractFaceDescriptor } = require('../utils/faceRecognition');

let bcrypt;
try {
    bcrypt = require('bcrypt');
} catch (_) {
    bcrypt = require('bcryptjs');
}

exports.getAllKaryawan = async (req, res) => {
    try {
        const rows = await KaryawanModel.findAll();
        res.json({ data: rows });
    } catch (error) {
        res.status(500).json({ message: 'Gagal mengambil data karyawan', error: error.message });
    }
};
exports.getKaryawan = exports.getAllKaryawan;

exports.createKaryawan = async (req, res) => {
    const { id_Admin, nama, jenis_Kelamin, email, password, no_Tlp, jabatan } = req.body;

    try {
        if (nama) {
            const namaTrim = nama.trim();
            if (/\d/.test(namaTrim)) {
                return res.status(400).json({ message: 'Nama hanya boleh berupa huruf (tanpa angka)!' });
            }
            if (namaTrim.length > 50) {
                return res.status(400).json({ message: 'Nama maksimal 50 karakter!' });
            }
        }

        if (email) {
            const emailTrim = email.trim().toLowerCase();
            if (emailTrim.length > 100) {
                return res.status(400).json({ message: 'Email maksimal 100 karakter!' });
            }
            const emailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)*\.[a-zA-Z]{2,}$/;
            if (!emailRegex.test(emailTrim) || emailTrim.includes('..')) {
                return res.status(400).json({ message: 'Format email tidak valid (contoh: nama@gmail.com atau nama@viffx.com)!' });
            }
        }

        if (no_Tlp) {
            const tlpTrim = no_Tlp.trim();
            if (!tlpTrim.startsWith('+628')) {
                return res.status(400).json({ message: 'Nomor telepon wajib diawali format +628!' });
            }
            const digitsAfter62 = tlpTrim.substring(3);
            if (!/^\d+$/.test(digitsAfter62)) {
                return res.status(400).json({ message: 'Nomor telepon hanya boleh berupa angka setelah +62!' });
            }
            if (digitsAfter62.length < 10) {
                return res.status(400).json({ message: 'Nomor telepon minimal 10 digit angka!' });
            }
            if (tlpTrim.length > 15) {
                return res.status(400).json({ message: 'Nomor telepon maksimal 15 karakter termasuk +62!' });
            }
            const existingPhone = await KaryawanModel.findByPhone(tlpTrim);
            if (existingPhone && (typeof id === 'undefined' || (existingPhone.id_Karyawan || existingPhone.id).toString() !== id.toString())) {
                return res.status(400).json({ message: 'Nomor telepon sudah digunakan oleh Akun Karyawan lain, masukkan nomor telepon lain!' });
            }
        }

        const existing = await KaryawanModel.findByEmail(email);
        if (existing) {
            return res.status(400).json({ message: 'Email sudah digunakan oleh karyawan lain!' });
        }

        let fotoWajahPath = null;
        let dataWajahVectorJson = null;

        if (req.file) {
            const cleanPath = req.file.path.replace(/\\/g, '/');
            const descriptor = await extractFaceDescriptor(cleanPath);
            if (!descriptor) {
                return res.status(400).json({
                    message: 'Foto ditolak: Wajah tidak terdeteksi dengan jelas! Gunakan foto wajah asli yang menghadap kamera.'
                });
            }
            fotoWajahPath = cleanPath;
            dataWajahVectorJson = JSON.stringify(descriptor);
        }

        const id_Karyawan_Baru = await KaryawanModel.create({
            id_Admin: id_Admin || 1,
            nama,
            jenis_Kelamin: jenis_Kelamin || 'Pria',
            email,
            password: password || '12345',
            no_Tlp,
            jabatan: jabatan || 'FP',
            foto_wajah: fotoWajahPath,
            data_wajah: dataWajahVectorJson
        });

        try {
            const jadwalRows = await JadwalModel.getMasterJadwal();
            const idJadwalMaster = jadwalRows.length > 0 ? jadwalRows[0].id_Jadwal : 1;
            const idAdminValid = (jadwalRows.length > 0 && jadwalRows[0].id_Admin) ? jadwalRows[0].id_Admin : 1;
            if (PresensiModel.createInitialRecord) {
                await PresensiModel.createInitialRecord({
                    id_Karyawan: id_Karyawan_Baru,
                    id_Jadwal: idJadwalMaster,
                    id_Admin: idAdminValid
                });
            }
        } catch (errSlot) {
            console.error('Info slot awal presensi:', errSlot.message);
        }

        res.status(201).json({
            message: 'Akun karyawan berhasil dibuat!',
            id_Karyawan: id_Karyawan_Baru
        });
    } catch (error) {
        console.error('ERROR CREATE KARYAWAN:', error);
        if (error.code === 'ER_DUP_ENTRY' || (error.message && error.message.includes('Duplicate entry'))) {
            if (error.message.includes('no_Tlp') || error.message.includes('telepon')) {
                return res.status(400).json({ message: 'Nomor telepon sudah digunakan oleh Akun Karyawan lain, masukkan nomor telepon lain!' });
            }
            if (error.message.includes('email')) {
                return res.status(400).json({ message: 'Alamat email sudah digunakan oleh karyawan lain!' });
            }
            return res.status(400).json({ message: 'Nomor telepon sudah digunakan oleh Akun Karyawan lain, masukkan nomor telepon lain!' });
        }
        res.status(500).json({
            message: `Gagal membuat akun karyawan: ${error.message}`,
            error: error.message
        });
    }
};
exports.tambahKaryawan = exports.createKaryawan;

exports.updateKaryawan = async (req, res) => {
    const id = req.params.id_Karyawan || req.params.id || req.body.id_Karyawan;
    const { nama, jenis_Kelamin, email, password, no_Tlp, jabatan } = req.body;

    try {
        const karyawanLama = await KaryawanModel.findById(id);
        if (!karyawanLama) {
            return res.status(404).json({ message: 'Data karyawan tidak ditemukan' });
        }

        if (nama) {
            const namaTrim = nama.trim();
            if (/\d/.test(namaTrim)) {
                return res.status(400).json({ message: 'Nama hanya boleh berupa huruf (tanpa angka)!' });
            }
            if (namaTrim.length > 50) {
                return res.status(400).json({ message: 'Nama maksimal 50 karakter!' });
            }
        }
        if (email) {
            const emailTrim = email.trim().toLowerCase();
            if (emailTrim.length > 100) {
                return res.status(400).json({ message: 'Email maksimal 100 karakter!' });
            }
            const emailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)*\.[a-zA-Z]{2,}$/;
            if (!emailRegex.test(emailTrim) || emailTrim.includes('..')) {
                return res.status(400).json({ message: 'Format email tidak valid (contoh: nama@gmail.com atau nama@viffx.com)!' });
            }
            const existingEmail = await KaryawanModel.findByEmail(emailTrim);
            if (existingEmail && (existingEmail.id_Karyawan || existingEmail.id).toString() !== id.toString()) {
                return res.status(400).json({ message: 'Alamat email sudah digunakan oleh karyawan lain!' });
            }
        }

        if (no_Tlp) {
            const tlpTrim = no_Tlp.trim();
            if (!tlpTrim.startsWith('+628')) {
                return res.status(400).json({ message: 'Nomor telepon wajib diawali format +628!' });
            }
            const digitsAfter62 = tlpTrim.substring(3);
            if (!/^\d+$/.test(digitsAfter62)) {
                return res.status(400).json({ message: 'Nomor telepon hanya boleh berupa angka setelah +62!' });
            }
            if (digitsAfter62.length < 10) {
                return res.status(400).json({ message: 'Nomor telepon minimal 10 digit angka!' });
            }
            if (tlpTrim.length > 15) {
                return res.status(400).json({ message: 'Nomor telepon maksimal 15 karakter termasuk +62!' });
            }
            const existingPhone = await KaryawanModel.findByPhone(tlpTrim);
            if (existingPhone && (typeof id === 'undefined' || (existingPhone.id_Karyawan || existingPhone.id).toString() !== id.toString())) {
                return res.status(400).json({ message: 'Nomor telepon sudah digunakan oleh Akun Karyawan lain, masukkan nomor telepon lain!' });
            }
        }

        let fotoWajahFinal = karyawanLama.foto_wajah || karyawanLama.foto_Wajah || null;
        let dataWajahFinal = karyawanLama.data_wajah || karyawanLama.data_Wajah || null;

        const sudahTerdaftarBiometrik = dataWajahFinal !== null &&
            dataWajahFinal.toString().trim() !== '' &&
            dataWajahFinal.toString().trim().toLowerCase() !== 'null';

        if (req.file) {
            if (sudahTerdaftarBiometrik) {
                return res.status(403).json({
                    message: 'Pendaftaran ditolak: Biometrik wajah hanya dapat didaftarkan 1 kali! Silakan hubungi Admin HRD jika ingin mereset data wajah.'
                });
            }

            const cleanPath = req.file.path.replace(/\\/g, '/');
            const descriptor = await extractFaceDescriptor(cleanPath);

            if (!descriptor) {
                return res.status(400).json({
                    message: 'Foto ditolak: Wajah manusia tidak terdeteksi dengan jelas pada foto yang Anda pilih!'
                });
            }

            fotoWajahFinal = cleanPath;
            dataWajahFinal = JSON.stringify(descriptor);
        } else if (typeof dataWajahFinal === 'object' && dataWajahFinal !== null) {
            dataWajahFinal = JSON.stringify(dataWajahFinal);
        }

        await KaryawanModel.update(id, {
            nama: nama || karyawanLama.nama,
            jenis_Kelamin: jenis_Kelamin || karyawanLama.jenis_Kelamin,
            email: email || karyawanLama.email,
            password: password || '',
            no_Tlp: no_Tlp || karyawanLama.no_Tlp,
            jabatan: jabatan || karyawanLama.jabatan,
            foto_wajah: fotoWajahFinal,
            data_wajah: dataWajahFinal
        });

        const updatedKaryawan = await KaryawanModel.findById(id);
        res.status(200).json({
            message: req.file
                ? 'Biometrik wajah berhasil didaftarkan dan dikunci!'
                : 'Profil berhasil diperbarui!',
            data: updatedKaryawan
        });
    } catch (error) {
        console.error('ERROR UPDATE KARYAWAN:', error);
        if (error.code === 'ER_DUP_ENTRY' || (error.message && error.message.includes('Duplicate entry'))) {
            if (error.message.includes('no_Tlp') || error.message.includes('telepon')) {
                return res.status(400).json({ message: 'Nomor telepon sudah digunakan oleh Akun Karyawan lain, masukkan nomor telepon lain!' });
            }
            if (error.message.includes('email')) {
                return res.status(400).json({ message: 'Alamat email sudah digunakan oleh karyawan lain!' });
            }
            return res.status(400).json({ message: 'Nomor telepon sudah digunakan oleh Akun Karyawan lain, masukkan nomor telepon lain!' });
        }
        res.status(500).json({
            message: 'Gagal memperbarui akun karyawan: ' + error.message,
            error: error.message
        });
    }
};
exports.editKaryawan = exports.updateKaryawan;
exports.ubahKaryawan = exports.updateKaryawan;

exports.ubahPasswordKaryawan = async (req, res) => {
  const id = req.params.id_Karyawan || req.params.id || req.body.id_Karyawan;
  const { password_lama, password_baru } = req.body;

  try {
    const karyawan = await KaryawanModel.findById(id);
    if (!karyawan) {
      return res.status(404).json({ message: 'Data karyawan tidak ditemukan!' });
    }

    let isMatch = false;
    const storedPass = (karyawan.password || '').toString();
    if (storedPass.startsWith('$2b$') || storedPass.startsWith('$2a$')) {
      isMatch = await bcrypt.compare(password_lama, storedPass);
    } else {
      isMatch = (password_lama === storedPass);
    }

    if (!isMatch) {
      return res.status(400).json({ message: 'Password lama yang Anda masukkan salah!' });
    }

    const strongPassRegex = /^(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])(?=.*[!@#$%*]).{8,255}$/;
    if (!password_baru || !strongPassRegex.test(password_baru)) {
      return res.status(400).json({
        message: 'Password baru wajib minimal 8 karakter dengan kombinasi huruf kapital, huruf kecil, angka, serta karakter spesial (!, @, #, $, %, *)!'
      });
    }

    if (password_baru === password_lama) {
      return res.status(400).json({
        message: 'Password baru tidak boleh sama dengan password lama!'
      });
    }

    let dataWajahTetap = karyawan.data_wajah || karyawan.data_Wajah || null;
    if (typeof dataWajahTetap === 'object' && dataWajahTetap !== null) {
      dataWajahTetap = JSON.stringify(dataWajahTetap);
    }

    await KaryawanModel.update(id, {
      nama: karyawan.nama,
      jenis_Kelamin: karyawan.jenis_Kelamin,
      email: karyawan.email,
      password: password_baru,
      no_Tlp: karyawan.no_Tlp,
      jabatan: karyawan.jabatan,
      data_wajah: dataWajahTetap
    });

    res.json({ message: 'Password akun berhasil diperbarui!' });
  } catch (error) {
    console.error('ERROR UBAH PASSWORD:', error);
    res.status(500).json({ message: 'Gagal mengubah password', error: error.message });
  }
};
exports.updatePasswordKaryawan = exports.ubahPasswordKaryawan;
exports.updatePassword = exports.ubahPasswordKaryawan;
exports.changePassword = exports.ubahPasswordKaryawan;

exports.deleteKaryawan = async (req, res) => {
    const id = req.params.id_Karyawan || req.params.id;
    try {
        await KaryawanModel.delete(id);
        res.json({ message: 'Data karyawan berhasil dihapus!' });
    } catch (error) {
        res.status(500).json({ message: 'Gagal menghapus karyawan', error: error.message });
    }
};
exports.hapusKaryawan = exports.deleteKaryawan;

exports.getAllJadwal = async (req, res) => {
    try {
        const rows = await JadwalModel.getMasterJadwal();
        res.json({ data: rows });
    } catch (error) {
        res.status(500).json({ message: 'Gagal mengambil jadwal kantor', error: error.message });
    }
};
exports.getJadwal = exports.getAllJadwal;

exports.updateJadwal = async (req, res) => {
    const { id_Jadwal } = req.params;
    const { id_Admin, jam_Masuk, jam_Pulang, titik_koordinat } = req.body;
    try {
        let koordinatFinal = null;
        if (titik_koordinat !== undefined && titik_koordinat !== null && titik_koordinat.toString().trim() !== '') {
            const parts = titik_koordinat.toString().split(',');
            if (parts.length !== 2) {
                return res.status(400).json({
                    message: 'Format titik koordinat tidak valid! Gunakan format "latitude, longitude" (contoh: -7.958585, 112.637174).'
                });
            }
            const lat = Number(parts[0].trim());
            const lon = Number(parts[1].trim());
            if (!Number.isFinite(lat) || !Number.isFinite(lon) || lat < -90 || lat > 90 || lon < -180 || lon > 180) {
                return res.status(400).json({
                    message: 'Titik koordinat berada di luar batas geografis (Latitude -90 s/d 90, Longitude -180 s/d 180)!'
                });
            }
            koordinatFinal = `${lat}, ${lon}`;
        }

        await JadwalModel.updateMasterJadwal(id_Jadwal, {
            id_Admin,
            jam_Masuk,
            jam_Pulang,
            titik_koordinat: koordinatFinal
        });
        res.json({ message: 'Master Jam Kerja SOP & Lokasi Kantor berhasil diperbarui!' });
    } catch (error) {
        res.status(500).json({ message: 'Gagal memperbarui jadwal kantor', error: error.message });
    }
};
exports.editJadwal = exports.updateJadwal;
exports.aturJadwal = exports.updateJadwal;

exports.resetBiometrikWajah = async (req, res) => {
    const id = req.params.id_Karyawan || req.params.id;
    const fs = require('fs');
    const path = require('path');

    try {
        const karyawan = await KaryawanModel.findById(id);
        if (!karyawan) {
            return res.status(404).json({ message: 'Data karyawan tidak ditemukan!' });
        }

        const oldFoto = karyawan.foto_wajah || karyawan.foto_Wajah;
        if (oldFoto && typeof oldFoto === 'string') {
            const fullPath = path.join(__dirname, '..', oldFoto);
            if (fs.existsSync(fullPath)) {
                try { fs.unlinkSync(fullPath); } catch (_) {}
            }
        }

        await KaryawanModel.resetWajah(id);

        const updated = await KaryawanModel.findById(id);
        res.status(200).json({
            message: `Biometrik wajah milik ${karyawan.nama} berhasil di-reset! Karyawan kini dapat mendaftarkan ulang wajahnya.`,
            data: updated
        });
    } catch (error) {
        console.error('ERROR RESET WAJAH:', error);
        res.status(500).json({
            message: 'Gagal mereset biometrik wajah: ' + error.message,
            error: error.message
        });
    }
};
exports.resetWajahKaryawan = exports.resetBiometrikWajah;