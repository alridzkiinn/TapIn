const multer = require('multer');
const path = require('path');
const fs = require('fs');

const uploadDirs = ['uploads/wajah', 'uploads/presensi', 'uploads/surat_izin'];
uploadDirs.forEach(dir => {
    if (!fs.existsSync(dir)) {
        fs.mkdirSync(dir, { recursive: true });
    }
});

const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        if (
            file.fieldname === 'foto_wajah' ||
            file.fieldname === 'foto_Wajah' ||
            file.fieldname === 'data_wajah' ||
            file.fieldname === 'data_Wajah'
        ) {
            cb(null, 'uploads/wajah/');
        } else if (
            file.fieldname === 'foto_Scan_Masuk' ||
            file.fieldname === 'foto_Scan_Keluar'
        ) {
            cb(null, 'uploads/presensi/');
        } else if (file.fieldname === 'bukti_Surat') {
            cb(null, 'uploads/surat_izin/');
        } else {
            cb(null, 'uploads/');
        }
    },
    filename: (req, file, cb) => {
        const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
        cb(null, file.fieldname + '-' + uniqueSuffix + path.extname(file.originalname));
    }
});

const upload = multer({ storage: storage });
module.exports = upload;