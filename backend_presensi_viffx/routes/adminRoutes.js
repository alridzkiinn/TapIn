const express = require('express');
const router = express.Router();
const adminController = require('../controllers/adminController');
const upload = require('../middlewares/uploadMiddleware');

router.get('/karyawan', adminController.getAllKaryawan);
router.post('/karyawan', upload.single('data_wajah'), adminController.createKaryawan);
router.put('/karyawan/:id_Karyawan', upload.single('data_wajah'), adminController.updateKaryawan);
router.put('/karyawan/:id_Karyawan/password', adminController.ubahPasswordKaryawan);
router.delete('/karyawan/:id_Karyawan', adminController.deleteKaryawan);

router.get('/jadwal', adminController.getAllJadwal);
router.put('/jadwal/:id_Jadwal', adminController.updateJadwal);

router.put('/karyawan/:id/reset-wajah', adminController.resetBiometrikWajah);
router.put('/karyawan/:id_Karyawan/reset-wajah', adminController.resetBiometrikWajah);

module.exports = router;