const express = require('express');
const router = express.Router();
const presensiController = require('../controllers/presensiController');
const upload = require('../middlewares/uploadMiddleware');

router.post('/masuk', upload.single('foto_Scan_Masuk'), presensiController.presensiMasuk);

router.put('/pulang', upload.single('foto_Scan_Keluar'), presensiController.presensiPulang);

router.get('/riwayat/:id_Karyawan', presensiController.getRiwayatKaryawan);

router.get('/rekap', presensiController.getAllPresensi);
router.get('/semua', presensiController.getAllPresensi);

module.exports = router;