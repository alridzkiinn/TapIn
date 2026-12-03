const PengajuanIzinModel = require('../models/pengajuanIzinModel');
const ApprovalModel = require('../models/approvalModel');
const PresensiModel = require('../models/presensiModel');
const db = require('../config/db');

const JENIS = {
    IZIN: 'Izin',
    SAKIT: 'Sakit',
    TERLAMBAT: 'terlambat',
    PULANG_CEPAT: 'pulang_cepat'
};

const AWALAN_KETERANGAN = {
    [JENIS.TERLAMBAT]: 'terlambat',
    [JENIS.PULANG_CEPAT]: 'pulang_cepat'
};

const BATAS_SUSULAN_HARI_KERJA = 2;
const HITUNG_HARI_KERJA = false;
const DAY_MS = 24 * 60 * 60 * 1000;

const getTodayWIB = () =>
    new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Jakarta' });

const toDateStr = (v) => {
    if (!v) return '';
    if (v instanceof Date) {
        const y = v.getFullYear();
        const m = String(v.getMonth() + 1).padStart(2, '0');
        const d = String(v.getDate()).padStart(2, '0');
        return `${y}-${m}-${d}`;
    }
    return String(v).slice(0, 10);
};

const parseTanggalUTC = (str) => {
    const [y, m, d] = toDateStr(str).split('-').map(Number);
    if (!y || !m || !d) return null;
    return Date.UTC(y, m - 1, d);
};

const isAkhirPekan = (tanggalStr) => {
    const t = parseTanggalUTC(tanggalStr);
    if (t === null) return false;
    const hari = new Date(t).getUTCDay();
    return hari === 0 || hari === 6;
};

const hitungSelisihHari = (todayStr, targetStr) => {
    const today = parseTanggalUTC(todayStr);
    const target = parseTanggalUTC(targetStr);
    if (today === null || target === null) return NaN;
    if (target > today) return -1;
    if ((today - target) / DAY_MS > 60) return 999;

    let jumlah = 0;
    for (let c = target + DAY_MS; c <= today; c += DAY_MS) {
        const hari = new Date(c).getUTCDay();
        if (!HITUNG_HARI_KERJA || (hari !== 0 && hari !== 6)) jumlah++;
    }
    return jumlah;
};

const normalisasiJenis = (jenis) => {
    const j = (jenis || '').toString().toLowerCase().trim().replace(/\s+/g, '_');
    switch (j) {
        case 'izin': return JENIS.IZIN;
        case 'sakit': return JENIS.SAKIT;
        case 'terlambat': return JENIS.TERLAMBAT;
        case 'pulang_cepat': return JENIS.PULANG_CEPAT;
        default: return null;
    }
};

const isJenisPresensi = (jenis) =>
    jenis === JENIS.TERLAMBAT || jenis === JENIS.PULANG_CEPAT;

const replaceApprovalTag = (teks, tagBaru) => {
    if (!teks) return '';
    return teks
        .replace(/\[(Menunggu Approval Admin|Disetujui Admin|Ditolak Admin)\]/g, tagBaru);
};

const cariIndexBagian = (parts, jenis) => {
    if (jenis === JENIS.PULANG_CEPAT) {
        return parts.findIndex((p) => {
            const low = p.trim().toLowerCase();
            return low.startsWith('pulang_cepat') || low.startsWith('pulang awal') || low.startsWith('pulang cepat');
        });
    }
    const awalan = AWALAN_KETERANGAN[jenis];
    if (!awalan) return -1;
    return parts.findIndex((p) => p.trim().toLowerCase().startsWith(awalan));
};

const ambilPresensiTerkait = async (idPresensi, idKaryawan, tanggal) => {
    let cekAbsen = null;
    if (idPresensi) {
        const [rows] = await db.query('SELECT * FROM presensi WHERE id_Presensi = ?', [idPresensi]);
        cekAbsen = rows[0] || null;
    }
    if (!cekAbsen) {
        cekAbsen = await PresensiModel.findByKaryawanAndDate(idKaryawan, toDateStr(tanggal));
    }
    return cekAbsen;
};

const teksBatasSusulan = () =>
    HITUNG_HARI_KERJA
        ? `${BATAS_SUSULAN_HARI_KERJA} hari kerja`
        : `${BATAS_SUSULAN_HARI_KERJA} hari (Batas H+2)`;

exports.ajukanIzin = async (req, res) => {
    const { id_Karyawan, jenis_Izin, alasan, tanggal_Pengajuan } = req.body;
    const bukti_Surat = req.file ? req.file.path.replace(/\\/g, '/') : null;

    try {
        const jenisValid = normalisasiJenis(jenis_Izin);
        if (jenisValid !== JENIS.IZIN && jenisValid !== JENIS.SAKIT) {
            return res.status(400).json({
                message: 'Jenis pengajuan tidak valid! Pengajuan manual hanya untuk Izin atau Sakit. Terlambat & Pulang Cepat dicatat otomatis saat scan presensi.'
            });
        }

        const today = getTodayWIB();
        const tglTarget = toDateStr(tanggal_Pengajuan || today);
        const selisih = hitungSelisihHari(today, tglTarget);

        if (Number.isNaN(selisih)) {
            return res.status(400).json({ message: 'Pengajuan ditolak: Format tanggal tidak valid!' });
        }

        if (isAkhirPekan(tglTarget)) {
            return res.status(400).json({
                message: 'Pengajuan ditolak: Hari Sabtu dan Minggu adalah hari libur operasional kantor!'
            });
        }

        if (selisih < 0) {
            return res.status(400).json({
                message: 'Pengajuan ditolak: Tidak dapat mengajukan izin/sakit untuk tanggal yang belum berjalan!'
            });
        }

        if (selisih > BATAS_SUSULAN_HARI_KERJA) {
            return res.status(400).json({
                message: `Pengajuan ditolak: Batas pengajuan izin/sakit susulan untuk mengganti status Alpha maksimal ${teksBatasSusulan()} setelah tanggal Alpha (${tglTarget}) dan sudah terlewati!`
            });
        }

        const isSusulan = selisih > 0;

        const [cekPengajuanTanggalIni] = await db.query(
            `SELECT id_Pengajuan_Izin, jenis_Izin 
             FROM pengajuan_izin 
             WHERE id_Karyawan = ? AND tanggal_Pengajuan = ? 
               AND LOWER(jenis_Izin) IN ('izin', 'sakit')`,
            [id_Karyawan, tglTarget]
        );

        if (cekPengajuanTanggalIni.length > 0) {
            return res.status(400).json({
                message: isSusulan
                    ? `Pengajuan ditolak: Anda sudah mengajukan izin/sakit untuk tanggal ${tglTarget}! Silakan gunakan tombol Edit (ikon pensil) jika ingin mengubah alasan atau mengunggah ulang surat.`
                    : 'Pengajuan ditolak: Anda sudah melakukan pengajuan izin/sakit untuk tidak masuk kerja hari ini! Silakan gunakan tombol Edit (ikon pensil) jika ingin mengubah alasan.'
            });
        }

        if (isSusulan) {
            await PresensiModel.syncDailyAttendanceSlots();
        }

        let cekAbsen = await PresensiModel.findByKaryawanAndDate(id_Karyawan, tglTarget);
        if (cekAbsen && cekAbsen.jam_Masuk !== null && cekAbsen.jam_Masuk.toString().trim() !== '') {
            return res.status(400).json({
                message: isSusulan
                    ? `Pengajuan ditolak: Anda tercatat sudah melakukan presensi masuk pada tanggal ${tglTarget}!`
                    : 'Pengajuan ditolak: Anda sudah melakukan presensi scan masuk pada hari ini!'
            });
        }

        if (isSusulan) {
            const statusLama = cekAbsen ? String(cekAbsen.status || '').trim().toLowerCase() : null;
            if (!cekAbsen || (statusLama !== '' && statusLama !== 'alpha')) {
                return res.status(400).json({
                    message: `Pengajuan ditolak: Tanggal ${tglTarget} tidak tercatat berstatus Alpha pada sistem, sehingga tidak dapat diajukan sebagai izin/sakit susulan!`
                });
            }
        }

        let idPresensiTerkait = cekAbsen ? cekAbsen.id_Presensi : null;

        if (!idPresensiTerkait && !isSusulan && PresensiModel.createInitialRecord) {
            const [jadwalRows] = await db.query('SELECT id_Jadwal, id_Admin FROM jadwal ORDER BY id_Jadwal ASC LIMIT 1');
            const idJadwalDefault = jadwalRows.length > 0 ? jadwalRows[0].id_Jadwal : 1;
            const idAdminDefault = (jadwalRows.length > 0 && jadwalRows[0].id_Admin) ? jadwalRows[0].id_Admin : 1;

            idPresensiTerkait = await PresensiModel.createInitialRecord({
                id_Karyawan,
                id_Jadwal: idJadwalDefault,
                id_Admin: idAdminDefault,
                tanggal: tglTarget
            });
        }

        const id_Pengajuan_Izin = await PengajuanIzinModel.create({
            id_Karyawan,
            id_Presensi: idPresensiTerkait,
            jenis_Izin: jenisValid,
            alasan: (alasan || '').trim(),
            tanggal_Pengajuan: tglTarget,
            bukti_Surat
        });

        if (idPresensiTerkait) {
            const labelSusulan = isSusulan ? ' (Susulan Pengganti Alpha)' : '';
            await db.query(
                `UPDATE presensi 
                 SET status = ?, keterangan = ? 
                 WHERE id_Presensi = ? AND jam_Masuk IS NULL`,
                [
                    jenisValid,
                    `Pengajuan ${jenisValid}${labelSusulan}: ${(alasan || '').trim()} [Menunggu Approval Admin]`,
                    idPresensiTerkait
                ]
            );
        }

        await ApprovalModel.createInitial(id_Pengajuan_Izin);

        res.status(201).json({
            message: isSusulan
                ? `Pengajuan ${jenisValid} susulan untuk tanggal ${tglTarget} berhasil dikirim! Status Alpha akan diganti setelah disetujui Admin.`
                : 'Pengajuan izin berhasil dikirim dan menunggu persetujuan Admin!'
        });
    } catch (error) {
        console.error('ERROR AJUKAN IZIN:', error);
        res.status(500).json({ message: 'Gagal mengajukan izin', error: error.message });
    }
};

exports.getAllIzin = async (req, res) => {
    try {
        const rows = await PengajuanIzinModel.findAllWithApproval();
        res.json({ data: rows });
    } catch (error) {
        res.status(500).json({ message: 'Gagal mengambil data izin', error: error.message });
    }
};

exports.verifikasiIzin = async (req, res) => {
    const { id_Approval } = req.params;
    const { id_Admin, status_Approval, tanggal_Approval, id_Jadwal } = req.body;

    try {
        await ApprovalModel.updateStatus(id_Approval, { id_Admin, status_Approval, tanggal_Approval });

        const detail = await ApprovalModel.findDetailById(id_Approval);
        if (detail) {
            const jenis = normalisasiJenis(detail.jenis_Izin);
            const tglPengajuanStr = toDateStr(detail.tanggal_Pengajuan);
            const apakahTanggalLampau = tglPengajuanStr !== '' && tglPengajuanStr < getTodayWIB();

            const cekAbsen = await ambilPresensiTerkait(
                detail.id_Presensi,
                detail.id_Karyawan,
                tglPengajuanStr
            );

            if (isJenisPresensi(jenis) && cekAbsen) {
                const tagBaru = status_Approval === 'Menunggu'
                    ? '[Menunggu Approval Admin]'
                    : `[${status_Approval} Admin]`;

                const parts = (cekAbsen.keterangan || '').split(' | ');
                let idx = cariIndexBagian(parts, jenis);

                if (idx === -1 && jenis === JENIS.TERLAMBAT) idx = 0;

                if (idx !== -1) {
                    parts[idx] = replaceApprovalTag(parts[idx], tagBaru);
                    await db.query(
                        'UPDATE presensi SET keterangan = ?, id_Admin = ? WHERE id_Presensi = ?',
                        [parts.join(' | '), id_Admin || 1, cekAbsen.id_Presensi]
                    );
                }
            } else if (jenis === JENIS.IZIN || jenis === JENIS.SAKIT) {
                if (status_Approval === 'Disetujui') {
                    if (cekAbsen) {
                        await db.query(
                            `UPDATE presensi 
                             SET id_Admin = ?, status = ?, keterangan = ?, alamat_Masuk = ? 
                             WHERE id_Presensi = ?`,
                            [
                                id_Admin || 1,
                                detail.jenis_Izin,
                                `${detail.jenis_Izin} Disetujui: ${detail.alasan}`,
                                `${detail.jenis_Izin} Disetujui HRD`,
                                cekAbsen.id_Presensi
                            ]
                        );
                    } else {
                        await PresensiModel.create({
                            id_Karyawan: detail.id_Karyawan,
                            id_Jadwal: id_Jadwal || 1,
                            id_Admin: id_Admin || 1,
                            foto_Scan_Masuk: detail.bukti_Surat || null,
                            koordinat_Gps: '-',
                            alamat: `${detail.jenis_Izin} Disetujui HRD`,
                            tanggal: tglPengajuanStr,
                            jam_Masuk: null,
                            status: detail.jenis_Izin,
                            keterangan: `${detail.jenis_Izin} Disetujui: ${detail.alasan}`
                        });
                    }
                } else if (status_Approval === 'Ditolak' && cekAbsen && !cekAbsen.jam_Masuk) {
                    if (apakahTanggalLampau) {
                        await db.query(
                            `UPDATE presensi 
                             SET status = 'Alpha', keterangan = ?, alamat_Masuk = NULL 
                             WHERE id_Presensi = ?`,
                            [
                                `Alpha (Pengajuan ${detail.jenis_Izin} Ditolak Admin: ${detail.alasan})`,
                                cekAbsen.id_Presensi
                            ]
                        );
                    } else {
                        await db.query(
                            `UPDATE presensi 
                             SET status = NULL, keterangan = NULL, alamat_Masuk = NULL 
                             WHERE id_Presensi = ?`,
                            [cekAbsen.id_Presensi]
                        );
                    }
                }
            }
        }

        res.json({ message: `Status approval berhasil diperbarui menjadi ${status_Approval}!` });
    } catch (error) {
        console.error('ERROR VERIFIKASI IZIN:', error);
        res.status(500).json({ message: `Gagal memverifikasi pengajuan: ${error.message}`, error: error.message });
    }
};

exports.editPengajuanIzin = async (req, res) => {
    const { id_Pengajuan_Izin } = req.params;
    const { jenis_Izin, alasan } = req.body;
    const bukti_Surat = req.file ? req.file.path.replace(/\\/g, '/') : null;

    try {
        if (!alasan || alasan.trim() === '') {
            return res.status(400).json({ message: 'Alasan tidak boleh kosong!' });
        }

        const [rows] = await db.query(
            'SELECT * FROM pengajuan_izin WHERE id_Pengajuan_Izin = ?',
            [id_Pengajuan_Izin]
        );
        if (rows.length === 0) {
            return res.status(404).json({ message: 'Data pengajuan tidak ditemukan!' });
        }

        const pengajuan = rows[0];
        const alasanBaru = alasan.trim();
        const jenisLama = normalisasiJenis(pengajuan.jenis_Izin);

        let jenisTetap;
        if (isJenisPresensi(jenisLama)) {
            jenisTetap = jenisLama;
        } else {
            const jenisKiriman = normalisasiJenis(jenis_Izin);
            jenisTetap = (jenisKiriman === JENIS.IZIN || jenisKiriman === JENIS.SAKIT)
                ? jenisKiriman
                : (jenisLama || pengajuan.jenis_Izin);

            const selisihEdit = hitungSelisihHari(getTodayWIB(), toDateStr(pengajuan.tanggal_Pengajuan));
            if (Number.isFinite(selisihEdit) && selisihEdit > BATAS_SUSULAN_HARI_KERJA) {
                return res.status(400).json({
                    message: `Pengajuan ulang ditolak: Batas waktu pengajuan izin/sakit (maksimal ${teksBatasSusulan()} setelah tanggal ${toDateStr(pengajuan.tanggal_Pengajuan)}) sudah terlewati!`
                });
            }
        }

        if (bukti_Surat) {
            await db.query(
                'UPDATE pengajuan_izin SET jenis_Izin = ?, alasan = ?, bukti_Surat = ? WHERE id_Pengajuan_Izin = ?',
                [jenisTetap, alasanBaru, bukti_Surat, id_Pengajuan_Izin]
            );
        } else {
            await db.query(
                'UPDATE pengajuan_izin SET jenis_Izin = ?, alasan = ? WHERE id_Pengajuan_Izin = ?',
                [jenisTetap, alasanBaru, id_Pengajuan_Izin]
            );
        }

        const [cols] = await db.query('SHOW COLUMNS FROM approval');
        const fkCol = cols.map(c => c.Field).includes('id_Pengajuan_Izin') ? 'id_Pengajuan_Izin' : 'id_Izin';

        await db.query(
            `UPDATE approval SET status_Approval = 'Menunggu', tanggal_Approval = NULL WHERE ${fkCol} = ?`,
            [id_Pengajuan_Izin]
        );

        const cekAbsen = await ambilPresensiTerkait(
            pengajuan.id_Presensi,
            pengajuan.id_Karyawan,
            pengajuan.tanggal_Pengajuan
        );

        if (cekAbsen) {
            if (isJenisPresensi(jenisTetap)) {
                const parts = (cekAbsen.keterangan || '').split(' | ');

                if (jenisTetap === JENIS.TERLAMBAT) {
                    const jamMasuk = cekAbsen.jam_Masuk || '-';
                    const idx = cariIndexBagian(parts, JENIS.TERLAMBAT);
                    const teksBaru = `Terlambat (${jamMasuk}): ${alasanBaru} [Menunggu Approval Admin]`;
                    parts[idx !== -1 ? idx : 0] = teksBaru;
                } else {
                    const jamKeluar = cekAbsen.jam_Keluar || '-';
                    const idx = cariIndexBagian(parts, JENIS.PULANG_CEPAT);
                    const teksBaru = `pulang_cepat (${jamKeluar}): ${alasanBaru} [Menunggu Approval Admin]`;
                    if (idx !== -1) {
                        parts[idx] = teksBaru;
                    } else {
                        parts.push(teksBaru);
                    }
                }

                await db.query(
                    'UPDATE presensi SET keterangan = ? WHERE id_Presensi = ?',
                    [parts.join(' | '), cekAbsen.id_Presensi]
                );
            } else if (!cekAbsen.jam_Masuk) {
                await db.query(
                    `UPDATE presensi 
                     SET status = ?, keterangan = ?, alamat_Masuk = NULL 
                     WHERE id_Presensi = ?`,
                    [
                        jenisTetap,
                        `Pengajuan ${jenisTetap}: ${alasanBaru} [Menunggu Approval Admin]`,
                        cekAbsen.id_Presensi
                    ]
                );
            }
        }

        res.json({
            message: 'Pengajuan berhasil diperbarui dan status approval telah direset menjadi Menunggu persetujuan Admin!'
        });
    } catch (error) {
        console.error('ERROR EDIT PENGAJUAN:', error);
        res.status(500).json({ message: `Gagal memperbarui pengajuan: ${error.message}`, error: error.message });
    }
};