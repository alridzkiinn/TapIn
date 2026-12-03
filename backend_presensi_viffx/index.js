const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');
const os = require('os');
require('dotenv').config();

const authRoutes = require('./routes/authRoutes');
const adminRoutes = require('./routes/adminRoutes');
const presensiRoutes = require('./routes/presensiRoutes');
const izinRoutes = require('./routes/izinRoutes');
const laporanRoutes = require('./routes/laporanRoutes');

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

const flutterWebPath = path.join(__dirname, '../mobile_presensi_viffx/build/web');
app.use(express.static(flutterWebPath));

app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

app.use('/api/auth', authRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/presensi', presensiRoutes);
app.use('/api/izin', izinRoutes);
app.use('/api/laporan', laporanRoutes);

app.get('/api/health', (req, res) => {
    res.json({
        status: 'success',
        message: 'Server Backend Presensi PT VIFFX Malang (3-Tier MVC) Berjalan Normal!'
    });
});

app.get('/', (req, res) => {
    const indexPath = path.join(flutterWebPath, 'index.html');
    if (fs.existsSync(indexPath)) {
        res.sendFile(indexPath);
    } else {
        res.send('Server Backend Presensi PT VIFFX Malang (3-Tier MVC) Berjalan Normal!');
    }
});

function getLanIpList() {
    const interfaces = os.networkInterfaces();
    const ips = [];
    for (const name of Object.keys(interfaces)) {
        for (const net of interfaces[name]) {
            if (net.family === 'IPv4' && !net.internal) {
                ips.push({ name, address: net.address });
            }
        }
    }
    return ips;
}

app.listen(PORT, '0.0.0.0', () => {
    const lanIps = getLanIpList();
    console.log(`🚀 Server berjalan di port ${PORT}:`);
    console.log(`   - Lokal PC Ini : http://localhost:${PORT}/`);
    lanIps.forEach(ip => {
        console.log(`   - Jaringan LAN (${ip.name}) : http://${ip.address}:${PORT}/`);
    });
    console.log(`   - Cek Status API : http://localhost:${PORT}/api/health`);
});
