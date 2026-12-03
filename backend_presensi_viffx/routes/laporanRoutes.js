const express = require('express');
const router = express.Router();
const laporanController = require('../controllers/laporanController');

router.get('/rekap', laporanController.getRekapLaporan);

module.exports = router;