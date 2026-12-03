const express = require('express');
const router = express.Router();
const izinController = require('../controllers/izinController');
const upload = require('../middlewares/uploadMiddleware');

router.post('/ajukan', upload.single('bukti_Surat'), izinController.ajukanIzin);

router.get('/', izinController.getAllIzin);

router.put('/verifikasi/:id_Approval', izinController.verifikasiIzin);

router.put('/edit/:id_Pengajuan_Izin', upload.single('bukti_Surat'), izinController.editPengajuanIzin);

module.exports = router;