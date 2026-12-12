import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/face_scanner_dialog.dart';
import '../../../widgets/success_toast.dart';
import '../karyawan_helpers.dart';

class PresensiTab extends StatefulWidget {
  final Map<String, dynamic> profilKaryawan;
  final List<dynamic> riwayatList;
  final List<dynamic> izinList;
  final int idJadwalAktif;
  final String jamMasukKantor;
  final String jamPulangKantor;
  final String statusKerjaKantor;
  final double kantorLat;
  final double kantorLon;
  final double maksRadiusMeter;
  final bool izinkanTestingAkhirPekan;
  final Future<void> Function() onRefreshData;
  final void Function(int tabIndex, {int? subTabIzin, String? filterStatusRiwayat}) onNavigateTab;
  final void Function() onBukaMenuProfil;
  final VoidCallback onBukaPengaturan;

  const PresensiTab({
    super.key,
    required this.profilKaryawan,
    required this.riwayatList,
    required this.izinList,
    required this.idJadwalAktif,
    required this.jamMasukKantor,
    required this.jamPulangKantor,
    required this.statusKerjaKantor,
    required this.kantorLat,
    required this.kantorLon,
    this.maksRadiusMeter = 150.0,
    this.izinkanTestingAkhirPekan = false,
    required this.onRefreshData,
    required this.onNavigateTab,
    required this.onBukaMenuProfil,
    required this.onBukaPengaturan,
  });

  @override
  State<PresensiTab> createState() => PresensiTabState();
}

class PresensiTabState extends State<PresensiTab> {
  late double _kantorLat;
  late double _kantorLon;

  String _koordinat = 'Belum diambil';
  String _alamat = 'Tekan tombol Absen Masuk / Absen Pulang untuk memindai';
  double? _jarakKeKantorMeter;
  XFile? _fotoScan;
  bool _isLoading = false;

  Timer? _clockTimer;
  String _waktuRealTime = '';

  @override
  void initState() {
    super.initState();
    _kantorLat = widget.kantorLat;
    _kantorLon = widget.kantorLon;
    _updateWaktuRealTime();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateWaktuRealTime());
  }

  @override
  void didUpdateWidget(covariant PresensiTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kantorLat != widget.kantorLat || oldWidget.kantorLon != widget.kantorLon) {
      _kantorLat = widget.kantorLat;
      _kantorLon = widget.kantorLon;
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _updateWaktuRealTime() {
    final now = DateTime.now();
    const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const namaBulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

    final hari = namaHari[now.weekday - 1];
    final tgl = now.day.toString().padLeft(2, '0');
    final bln = namaBulan[now.month - 1];
    final thn = now.year;
    final jam = DateFormat('HH:mm:ss').format(now);

    if (!mounted) return;
    setState(() {
      _waktuRealTime = '$hari, $tgl $bln $thn  •  $jam';
    });
  }

  String get _jabatanKaryawan => (widget.profilKaryawan['jabatan'] ?? 'FP').toString().trim();

  bool get _isJabatanWajibKantor => _jabatanKaryawan == 'FP' || _jabatanKaryawan == 'Asman';

  bool get _apakahDiLokasiKantor {
    return _jarakKeKantorMeter != null &&
        _jarakKeKantorMeter! <= widget.maksRadiusMeter;
  }

  bool get _sudahDaftarBiometrik {
    final dWajah = widget.profilKaryawan['data_wajah'] ?? widget.profilKaryawan['data_Wajah'];
    final fWajah = widget.profilKaryawan['foto_wajah'] ?? widget.profilKaryawan['foto_Wajah'];
    final bool hasDataWajah = dWajah != null &&
        dWajah.toString().trim().isNotEmpty &&
        dWajah.toString().trim().toLowerCase() != 'null';
    final bool hasFotoWajah = fWajah != null &&
        fWajah.toString().trim().isNotEmpty &&
        fWajah.toString().trim().toLowerCase() != 'null';
    return hasDataWajah || hasFotoWajah;
  }

  void _tampilkanPeringatanWajibDaftarBiometrik() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            AppIcon.duotone(
              SolarIconsBoldDuotone.dangerTriangle,
              color: Color(0xFFE8630A),
              size: 26,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Biometrik Belum Terdaftar',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF001E6C)),
              ),
            ),
          ],
        ),
        content: const Text(
          'Harap Daftarkan Biometrik wajah dahulu pada menu Profil untuk melakukan kegiatan presensi.',
          style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF334155)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Nanti', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF001E6C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onBukaMenuProfil();
            },
            child: const Text('Buka Menu Profil', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _tampilkanDialogDitolakJamOperasional({
    required String jamSekarang,
    required String jamPulangKantor,
  }) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = context.isDark;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: AppIcon.duotone(
                  SolarIconsBoldDuotone.clockCircle,
                  color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Presensi Masuk Ditolak',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF001E6C),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jam operasional kantor untuk presensi masuk telah berakhir.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : const Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jam Pulang Kantor:',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          '$jamPulangKantor WIB',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Waktu Scan Saat Ini:',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          '$jamSekarang WIB',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Anda tidak dapat melakukan presensi scan masuk karena waktu saat ini sudah melewati batas jam kerja kantor ($jamPulangKantor).',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF001E6C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _tampilkanDialogDitolakRadiusKantor({
    required bool isMasuk,
    required String jarakStr,
    required String alamatLokasi,
  }) {
    final jenis = isMasuk ? 'Masuk' : 'Pulang';
    final maksRadius = widget.maksRadiusMeter.round();

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = context.isDark;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: AppIcon.duotone(
                  SolarIconsBoldDuotone.mapPoint,
                  color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Presensi $jenis Ditolak',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF001E6C),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lokasi Anda berada di luar radius area kantor PT VIF Malang.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : const Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jabatan:',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          '$_jabatanKaryawan (Wajib di Kantor)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF001E6C),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jarak Anda Saat Ini:',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          jarakStr,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Batas Maksimal Radius:',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          '$maksRadius meter',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    if (alamatLokasi.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lokasi:',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              alamatLokasi,
                              textAlign: TextAlign.end,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white70 : const Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF001E6C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _resetScanData() {
    setState(() {
      _fotoScan = null;
      _koordinat = 'Belum diambil';
      _alamat = 'Tekan tombol Absen Masuk / Absen Pulang untuk memindai';
      _jarakKeKantorMeter = null;
    });
  }

  void _terapkanKoordinatKantor(dynamic master) {
    if (master == null) return;
    final raw = (master['titik_koordinat'] ?? master['titik_Koordinat'] ?? '')
        .toString();
    final parts = raw.split(',');
    if (parts.length != 2) return;
    final lat = double.tryParse(parts[0].trim());
    final lon = double.tryParse(parts[1].trim());
    if (lat == null || lon == null) return;
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return;
    _kantorLat = lat;
    _kantorLon = lon;
  }

  Future<bool> _ambilFotoDanLokasi({String title = 'Verifikasi Wajah Presensi'}) async {
    setState(() => _isLoading = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _koordinat = '${pos.latitude}, ${pos.longitude}';

      try {
        final jadwalTerbaru = await ApiService.getJadwal();
        if (jadwalTerbaru.isNotEmpty) {
          _terapkanKoordinatKantor(jadwalTerbaru.first);
        }
      } catch (_) {}

      _jarakKeKantorMeter = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        _kantorLat,
        _kantorLon,
      );

      try {
        final geoRes = await http.get(
          Uri.parse(
            'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}',
          ),
          headers: {'User-Agent': 'PresensiVIFFXApp/1.0'},
        );
        if (geoRes.statusCode == 200) {
          final geoData = jsonDecode(geoRes.body);
          _alamat = geoData['display_name'] ?? 'Malang, Jawa Timur ($_koordinat)';
        } else {
          _alamat = 'Malang, Jawa Timur ($_koordinat)';
        }
      } catch (_) {
        _alamat = 'Lokasi GPS Terdeteksi ($_koordinat)';
      }

      if (!mounted) return false;

      final XFile? foto = await FaceScannerDialog.show(
        context,
        title: title,
        subtitle: 'Hadapkan wajah lurus ke kamera untuk presensi',
        buttonText: title.contains('Masuk')
            ? 'Verifikasi Wajah Masuk'
            : title.contains('Pulang')
                ? 'Verifikasi Wajah Pulang'
                : 'Verifikasi Wajah Presensi',
        initialAlamat: _alamat,
        initialKoordinat: _koordinat,
        onLocationUpdated: (newAlamat, newKoord) {
          if (mounted) {
            setState(() {
              _alamat = newAlamat;
              _koordinat = newKoord;
              if (newKoord.contains(',')) {
                final parts = newKoord.split(',');
                final lat = double.tryParse(parts[0].trim());
                final lon = double.tryParse(parts[1].trim());
                if (lat != null && lon != null) {
                  _jarakKeKantorMeter = Geolocator.distanceBetween(
                    lat,
                    lon,
                    _kantorLat,
                    _kantorLon,
                  );
                }
              }
            });
          }
        },
      );

      if (foto != null) {
        if (_koordinat.contains(',')) {
          final parts = _koordinat.split(',');
          final lat = double.tryParse(parts[0].trim());
          final lon = double.tryParse(parts[1].trim());
          if (lat != null && lon != null) {
            _jarakKeKantorMeter = Geolocator.distanceBetween(
              lat,
              lon,
              _kantorLat,
              _kantorLon,
            );
          }
        }
        setState(() {
          _fotoScan = foto;
        });
        return true;
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pengambilan foto wajah dibatalkan.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil lokasi/kamera: $e'), backgroundColor: Colors.red),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _tampilkanDialogScanWajahDanGps({
    required String judulDialog,
    required String labelTombolKonfirmasi,
    Color warnaTombol = const Color(0xFF001E6C),
  }) async {
    final isMasuk = judulDialog.toLowerCase().contains('masuk');
    final jamScan = DateFormat('HH:mm:ss').format(DateTime.now());

    String statusLabel = 'Tepat Waktu';
    Color statusBg = const Color(0xFFDCFCE7);
    Color statusFg = const Color(0xFF16A34A);

    final isLewatJamPulang = isMasuk && (timeToSeconds(jamScan) > timeToSeconds(widget.jamPulangKantor));

    if (isMasuk) {
      final isTerlambat = timeToSeconds(jamScan) > timeToSeconds(widget.jamMasukKantor);
      if (isLewatJamPulang) {
        statusLabel = 'Jam Kantor Berakhir';
        statusBg = const Color(0xFFFEE2E2);
        statusFg = const Color(0xFFDC2626);
      } else if (isTerlambat) {
        statusLabel = 'Terlambat';
        statusBg = const Color(0xFFFEF3C7);
        statusFg = const Color(0xFFD97706);
      } else {
        statusLabel = 'Tepat Waktu';
        statusBg = const Color(0xFFDCFCE7);
        statusFg = const Color(0xFF16A34A);
      }
    } else {
      final detikScan = timeToSeconds(jamScan);
      final detikSOP = timeToSeconds(widget.jamPulangKantor);
      final selisih = detikScan - detikSOP;
      if (selisih < 0) {
        statusLabel = 'Pulang Cepat';
        statusBg = const Color(0xFFFEF3C7);
        statusFg = const Color(0xFFD97706);
      } else if (selisih >= 3600) {
        statusLabel = 'Lembur';
        statusBg = const Color(0xFFEDE9FE);
        statusFg = const Color(0xFF7C3AED);
      } else {
        statusLabel = 'Tepat Waktu';
        statusBg = const Color(0xFFDCFCE7);
        statusFg = const Color(0xFF16A34A);
      }
    }

    final String labelRadius;
    final Color radiusBg;
    final Color radiusFg;

    if (_koordinat == 'Belum diambil') {
      labelRadius = 'GPS Belum Terdeteksi';
      radiusBg = const Color(0xFFF1F5F9);
      radiusFg = const Color(0xFF64748B);
    } else if (_apakahDiLokasiKantor) {
      labelRadius = '✓ Di Area Kantor PT VIF';
      radiusBg = const Color(0xFFDCFCE7);
      radiusFg = const Color(0xFF16A34A);
    } else {
      final jarak = _jarakKeKantorMeter?.round() ?? 0;
      labelRadius = '📍 Luar Area (${jarak}m)';
      radiusBg = const Color(0xFFFEE2E2);
      radiusFg = const Color(0xFFDC2626);
    }

    final konfirmasi = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final isDark = context.isDark;
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.88,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFFEF3C7),
                    ),
                    child: Center(
                      child: AppIcon.duotone(
                        SolarIconsBoldDuotone.checkCircle,
                        color: isDark ? const Color(0xFFFCD900) : const Color(0xFF001E6C),
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Text(
                    judulDialog,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF001E6C),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pastikan foto wajah dan lokasi GPS Anda sudah sesuai.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),

                  Container(
                    width: 145,
                    height: 145,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF001E6C),
                        width: 2,
                      ),
                      color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade100,
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0F000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _fotoScan == null
                          ? const Center(child: AppIcon('scan-face', size: 64, color: Colors.grey))
                          : kIsWeb
                              ? Image.network(_fotoScan!.path, fit: BoxFit.cover)
                              : Image.file(File(_fotoScan!.path), fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              'Jenis Presensi',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isMasuk
                                        ? (isDark ? const Color(0xFF1E3A8A) : const Color(0xFFEFF6FF))
                                        : (isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7)),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    isMasuk ? 'Scan Masuk' : 'Scan Pulang',
                                    style: TextStyle(
                                      color: isMasuk
                                          ? (isDark ? const Color(0xFF93C5FD) : const Color(0xFF001E6C))
                                          : (isDark ? const Color(0xFFFDE68A) : const Color(0xFFD97706)),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: 14,
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),

                        Row(
                          children: [
                            Text(
                              'Waktu Scan',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$jamScan WIB',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  color: isDark ? Colors.white : const Color(0xFF001E6C),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: 14,
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),

                        Row(
                          children: [
                            Text(
                              'Status Presensi',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: TextStyle(
                                      color: statusFg,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: 14,
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),

                        Row(
                          children: [
                            Text(
                              'Radius Kantor',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: radiusBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    labelRadius,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: radiusFg,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: 14,
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lokasi GPS',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _alamat,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      color: isDark ? Colors.white : const Color(0xFF001E6C),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _koordinat,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        if (_isJabatanWajibKantor && !_apakahDiLokasiKantor) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA),
                              ),
                            ),
                            child: Row(
                              children: [
                                const AppIcon.duotone(
                                  SolarIconsBoldDuotone.infoCircle,
                                  size: 15,
                                  color: Color(0xFFDC2626),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Jabatan $_jabatanKaryawan wajib presensi di area kantor (maks ${widget.maksRadiusMeter.round()}m).',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (isLewatJamPulang) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA),
                              ),
                            ),
                            child: Row(
                              children: [
                                const AppIcon.duotone(
                                  SolarIconsBoldDuotone.dangerCircle,
                                  size: 16,
                                  color: Color(0xFFDC2626),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Jam operasional kantor telah berakhir (${widget.jamPulangKantor}). Presensi masuk tidak dapat dilakukan.',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  Builder(
                    builder: (context) {
                      final isLuarRadiusWajib =
                          _isJabatanWajibKantor && !_apakahDiLokasiKantor;
                      final isDitolak = isLewatJamPulang || isLuarRadiusWajib;
                      final labelDitolak = isLewatJamPulang
                          ? 'Presensi Masuk Ditutup'
                          : 'Di Luar Radius Kantor';

                      return SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDitolak
                                ? (isDark
                                    ? const Color(0xFF334155)
                                    : Colors.grey.shade400)
                                : const Color(0xFF001E6C),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: isDitolak ? 0 : 2,
                          ),
                          onPressed:
                              isDitolak ? null : () => Navigator.pop(ctx, true),
                          icon: AppIcon.duotone(
                            isDitolak
                                ? SolarIconsBoldDuotone.forbiddenCircle
                                : SolarIconsBoldDuotone.checkCircle,
                            color: Colors.white,
                            size: 20,
                          ),
                          label: Text(
                            isDitolak ? labelDitolak : labelTombolKonfirmasi,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text(
                        'Batal / Foto Ulang',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    return konfirmasi == true;
  }

  bool _cekSudahIzinTidakMasukHariIni(String tanggalHariIni) {
    for (var raw in widget.izinList) {
      final item = Map<dynamic, dynamic>.from(raw as Map);
      final tgl = formatTanggal(item['tanggal_Pengajuan']);
      final jenis = (item['jenis_Izin'] ?? '').toString().toLowerCase().trim();
      final statusApproval = (item['status_Approval'] ?? 'Menunggu').toString().toLowerCase().trim();

      if (tgl == tanggalHariIni &&
          (jenis == 'izin' || jenis == 'sakit') &&
          statusApproval != 'ditolak') {
        return true;
      }
    }

    for (var raw in widget.riwayatList) {
      final item = Map<dynamic, dynamic>.from(raw as Map);
      final tgl = formatTanggal(item['tanggal']);
      final status = (item['status'] ?? '').toString().toLowerCase().trim();
      if (tgl == tanggalHariIni && (status == 'izin' || status == 'sakit')) {
        return true;
      }
    }

    return false;
  }

  Future<void> submitPresensiMasuk() async {
    await widget.onRefreshData();

    final now = DateTime.now();
    final hariIni = now.weekday;
    final tanggal = DateFormat('yyyy-MM-dd').format(now);
    final jamSekarang = DateFormat('HH:mm:ss').format(now);

    if (!widget.izinkanTestingAkhirPekan &&
        (hariIni == DateTime.saturday || hariIni == DateTime.sunday)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presensi ditolak: Jadwal kantor hanya berlaku hari Senin s/d Jumat (Sabtu & Minggu libur).'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (timeToSeconds(jamSekarang) > timeToSeconds(widget.jamPulangKantor)) {
      if (!mounted) return;
      _tampilkanDialogDitolakJamOperasional(
        jamSekarang: jamSekarang,
        jamPulangKantor: widget.jamPulangKantor,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Presensi Masuk Ditolak! Jam operasional kantor telah berakhir (${widget.jamPulangKantor}). Anda tidak dapat melakukan presensi masuk pada pukul $jamSekarang.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_cekSudahIzinTidakMasukHariIni(tanggal)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Anda tidak bisa melakukan scan masuk karena anda telah melakukan pengajuan izin untuk tidak masuk hari ini',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    for (var item in widget.riwayatList) {
      final mapItem = Map<dynamic, dynamic>.from(item as Map);
      if (formatTanggal(mapItem['tanggal']) == tanggal &&
          mapItem['jam_Masuk'] != null &&
          mapItem['jam_Masuk'].toString().trim().isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Anda sudah melakukan presensi masuk hari ini!'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    if (!_sudahDaftarBiometrik) {
      if (!mounted) return;
      _tampilkanPeringatanWajibDaftarBiometrik();
      return;
    }

    _resetScanData();
    final berhasilAmbil = await _ambilFotoDanLokasi(title: 'Scan Wajah Masuk');
    if (!berhasilAmbil || _fotoScan == null || _koordinat == 'Belum diambil') {
      return;
    }

    if (_isJabatanWajibKantor && !_apakahDiLokasiKantor) {
      final jarakStr = _jarakKeKantorMeter != null
          ? '${_jarakKeKantorMeter!.round()} meter'
          : 'di luar area';
      final alamatLokasi = _alamat;
      _resetScanData();
      if (!mounted) return;
      _tampilkanDialogDitolakRadiusKantor(
        isMasuk: true,
        jarakStr: jarakStr,
        alamatLokasi: alamatLokasi,
      );
      return;
    }

    if (!mounted) return;
    final lanjutkan = await _tampilkanDialogScanWajahDanGps(
      judulDialog: 'Verifikasi Scan Masuk',
      labelTombolKonfirmasi: 'Kirim Presensi Masuk',
      warnaTombol: const Color(0xFF001E6C),
    );
    if (!lanjutkan) {
      _resetScanData();
      return;
    }

    final jamMasuk = DateFormat('HH:mm:ss').format(DateTime.now());

    if (timeToSeconds(jamMasuk) > timeToSeconds(widget.jamPulangKantor)) {
      _resetScanData();
      if (!mounted) return;
      _tampilkanDialogDitolakJamOperasional(
        jamSekarang: jamMasuk,
        jamPulangKantor: widget.jamPulangKantor,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Presensi Masuk Ditolak! Jam operasional kantor telah berakhir (${widget.jamPulangKantor}). Anda tidak dapat melakukan presensi masuk pada pukul $jamMasuk.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final isTerlambat = timeToSeconds(jamMasuk) > timeToSeconds(widget.jamMasukKantor);
    String alasanTerlambat = '';

    if (!_isJabatanWajibKantor && isTerlambat) {
      _resetScanData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Presensi Masuk Ditolak! Jabatan $_jabatanKaryawan wajib melakukan scan masuk sebelum jam masuk kantor (${widget.jamMasukKantor}). Waktu saat ini: $jamMasuk.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isJabatanWajibKantor && isTerlambat) {
      if (!mounted) return;
      final alasanTerlambatCtrl = TextEditingController();
      final confirm = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Row(
            children: [
              AppIcon('alert-triangle', color: context.fg(Colors.orange.shade800)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Form Keterlambatan ($_jabatanKaryawan)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jam masuk kantor adalah ${widget.jamMasukKantor}, sedangkan waktu scan Anda pukul $jamMasuk.\n\n'
                'Sesuai aturan jabatan $_jabatanKaryawan, alasan keterlambatan Anda akan diajukan untuk Approval Admin HRD:',
                style: TextStyle(fontSize: 13, color: context.fg(Colors.black87), height: 1.35),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: alasanTerlambatCtrl,
                minLines: 2,
                maxLines: 3,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: 'Alasan Terlambat (Wajib Diisi)',
                  labelStyle: const TextStyle(fontSize: 13),
                  hintText: 'Contoh: Macet / Ban bocor / Hujan deras',
                  hintMaxLines: 2,
                  hintStyle: TextStyle(fontSize: 12.5, color: Colors.grey.shade500),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade800,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kirim & Ajukan Approval', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (confirm != true) {
        _resetScanData();
        return;
      }
      alasanTerlambat = alasanTerlambatCtrl.text.trim();
      if (alasanTerlambat.isEmpty) {
        _resetScanData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alasan keterlambatan wajib diisi!'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiService.baseUrl}/presensi/masuk'),
      );

      request.fields['id_Karyawan'] = widget.profilKaryawan['id_Karyawan'].toString();
      request.fields['id_Jadwal'] = widget.idJadwalAktif.toString();
      request.fields['koordinat_Gps'] = _koordinat;
      request.fields['alamat'] = _alamat;
      request.fields['tanggal'] = tanggal;
      request.fields['jam_Masuk'] = jamMasuk;
      request.fields['alasan_terlambat'] = alasanTerlambat;

      final bytes = await _fotoScan!.readAsBytes();
      request.files.add(http.MultipartFile.fromBytes(
        'foto_Scan_Masuk',
        bytes,
        filename: _fotoScan!.name,
      ));

      final response = await request.send();
      final respStr = await response.stream.bytesToString();
      final decoded = jsonDecode(respStr);

      _resetScanData();
      await widget.onRefreshData();

      if (!mounted) return;
      final pesan = (decoded['message'] ?? respStr).toString();
      if (response.statusCode == 201 || response.statusCode == 200) {
        showAutoCloseSuccessPopup(context, pesan);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> submitPresensiPulang() async {
    await widget.onRefreshData();

    final now = DateTime.now();
    final hariIni = now.weekday;
    final tanggal = DateFormat('yyyy-MM-dd').format(now);

    if (!widget.izinkanTestingAkhirPekan &&
        (hariIni == DateTime.saturday || hariIni == DateTime.sunday)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presensi pulang ditolak: Jadwal kantor hanya berlaku hari Senin s/d Jumat (Sabtu & Minggu libur).'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_cekSudahIzinTidakMasukHariIni(tanggal)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Anda tidak bisa melakukan scan keluar karena anda telah melakukan pengajuan izin untuk tidak masuk hari ini',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Map<dynamic, dynamic>? absenHariIni;
    for (var item in widget.riwayatList) {
      final mapItem = Map<dynamic, dynamic>.from(item as Map);
      if (formatTanggal(mapItem['tanggal']) == tanggal) {
        absenHariIni = mapItem;
        break;
      }
    }

    final sudahMasuk = absenHariIni != null &&
        absenHariIni['jam_Masuk'] != null &&
        absenHariIni['jam_Masuk'].toString().trim().isNotEmpty;

    if (!sudahMasuk) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presensi pulang ditolak: Anda belum melakukan presensi masuk hari ini!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final sudahPulang = absenHariIni['jam_Keluar'] != null &&
        absenHariIni['jam_Keluar'].toString().trim().isNotEmpty;

    if (!_sudahDaftarBiometrik) {
      if (!mounted) return;
      _tampilkanPeringatanWajibDaftarBiometrik();
      return;
    }

    if (sudahPulang) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda sudah melakukan presensi pulang hari ini!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _resetScanData();
    final berhasilAmbil = await _ambilFotoDanLokasi(title: 'Scan Wajah Pulang');
    if (!berhasilAmbil || _fotoScan == null || _koordinat == 'Belum diambil') {
      return;
    }

    if (_isJabatanWajibKantor && !_apakahDiLokasiKantor) {
      final jarakStr = _jarakKeKantorMeter != null
          ? '${_jarakKeKantorMeter!.round()} meter'
          : 'di luar area';
      final alamatLokasi = _alamat;
      _resetScanData();
      if (!mounted) return;
      _tampilkanDialogDitolakRadiusKantor(
        isMasuk: false,
        jarakStr: jarakStr,
        alamatLokasi: alamatLokasi,
      );
      return;
    }

    if (!mounted) return;
    final lanjutkan = await _tampilkanDialogScanWajahDanGps(
      judulDialog: 'Verifikasi Scan Pulang',
      labelTombolKonfirmasi: 'Kirim Presensi Pulang',
      warnaTombol: const Color(0xFF001E6C),
    );
    if (!lanjutkan) {
      _resetScanData();
      return;
    }

    final jamKeluar = DateFormat('HH:mm:ss').format(DateTime.now());
    final detikKeluar = timeToSeconds(jamKeluar);
    final detikSOPPulang = timeToSeconds(widget.jamPulangKantor);
    final selisihDetik = detikKeluar - detikSOPPulang;

    String keterangan = '';

    if (!_isJabatanWajibKantor && selisihDetik < 0) {
      _resetScanData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Presensi Pulang Ditolak! Jabatan $_jabatanKaryawan wajib melakukan scan keluar setelah jam pulang kantor (${widget.jamPulangKantor}). Waktu saat ini: $jamKeluar.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isJabatanWajibKantor && selisihDetik < 0) {
      if (!mounted) return;
      final alasanCtrl = TextEditingController();
      final confirm = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Row(
            children: [
              AppIcon('info-circle', color: context.fg(Colors.orange)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Form Pulang Cepat ($_jabatanKaryawan)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jam pulang kantor adalah ${widget.jamPulangKantor}, sedangkan waktu scan keluar Anda pukul $jamKeluar.\n\n'
                'Sesuai aturan jabatan $_jabatanKaryawan, alasan pulang cepat Anda akan diajukan untuk Approval Admin HRD:',
                style: TextStyle(fontSize: 13, color: context.fg(Colors.black87), height: 1.35),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: alasanCtrl,
                minLines: 2,
                maxLines: 3,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: 'Alasan Pulang Cepat (Wajib Diisi)',
                  labelStyle: const TextStyle(fontSize: 13),
                  hintText: 'Contoh: Izin urusan keluarga / Sakit mendadak / Perjalanan dinas',
                  hintMaxLines: 2,
                  hintStyle: TextStyle(fontSize: 12.5, color: Colors.grey.shade500),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade800,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kirim & Ajukan Approval', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (confirm != true) {
        _resetScanData();
        return;
      }
      keterangan = alasanCtrl.text.trim();
      if (keterangan.isEmpty) {
        _resetScanData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alasan pulang cepat wajib diisi!'), backgroundColor: Colors.red),
        );
        return;
      }
    } else if (selisihDetik >= 3600) {
      if (!mounted) return;
      final durasiJam = selisihDetik ~/ 3600;
      final durasiMenit = (selisihDetik % 3600) ~/ 60;
      final alasanLemburCtrl = TextEditingController();

      final confirm = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Row(
            children: [
              AppIcon('moon', color: context.fg(Colors.indigo.shade800)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Form Presensi Lembur ($_jabatanKaryawan)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.tint(Colors.indigo.shade50),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: context.tint(Colors.indigo.shade200)),
                ),
                child: Text(
                  'Jam pulang kantor adalah ${widget.jamPulangKantor}, sedangkan waktu scan keluar Anda pukul $jamKeluar '
                  '(Melewati +$durasiJam jam $durasiMenit menit — Kategori LEMBUR $_jabatanKaryawan).',
                  style: TextStyle(fontSize: 12.5, color: context.fg(Colors.indigo.shade900), fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: alasanLemburCtrl,
                minLines: 2,
                maxLines: 3,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: 'Alasan / Kegiatan Lembur (Wajib Diisi)',
                  labelStyle: const TextStyle(fontSize: 13),
                  hintText: 'Contoh: Kunjungan prospek nasabah luar kota / Rapat evaluasi',
                  hintMaxLines: 2,
                  hintStyle: TextStyle(fontSize: 12.5, color: Colors.grey.shade500),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo.shade800,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              icon: const AppIcon('send', size: 16),
              label: const Text('Kirim Presensi Lembur', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (confirm != true) {
        _resetScanData();
        return;
      }
      keterangan = alasanLemburCtrl.text.trim();
      if (keterangan.isEmpty) {
        _resetScanData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alasan / kegiatan lembur wajib diisi!'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse('${ApiService.baseUrl}/presensi/pulang'),
      );

      request.fields['id_Karyawan'] = widget.profilKaryawan['id_Karyawan'].toString();
      request.fields['tanggal'] = tanggal;
      request.fields['jam_Keluar'] = jamKeluar;
      request.fields['keterangan'] = keterangan;
      request.fields['koordinat_Gps'] = _koordinat;
      request.fields['alamat'] = _alamat;

      final bytes = await _fotoScan!.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'foto_Scan_Keluar',
          bytes,
          filename: _fotoScan!.name,
        ),
      );

      final streamedRes = await request.send();
      final respStr = await streamedRes.stream.bytesToString();
      final decoded = jsonDecode(respStr);

      _resetScanData();
      await widget.onRefreshData();

      if (!mounted) return;
      final pesan = (decoded['message'] ?? respStr).toString();
      if (streamedRes.statusCode == 200) {
        showAutoCloseSuccessPopup(context, pesan);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void onCenterCameraTapped() {
    if (!_sudahDaftarBiometrik) {
      _tampilkanPeringatanWajibDaftarBiometrik();
      return;
    }

    final hariIni = _riwayatHariIni;
    final jamMasuk = (hariIni?['jam_Masuk'] ?? '').toString().trim();
    final jamKeluar = (hariIni?['jam_Keluar'] ?? '').toString().trim();

    if (jamMasuk.isEmpty) {
      submitPresensiMasuk();
    } else if (jamKeluar.isEmpty) {
      submitPresensiPulang();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              AppIcon.duotone(
                SolarIconsBoldDuotone.checkCircle,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Anda sudah menyelesaikan presensi Masuk & Pulang hari ini.',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF035397),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        ),
      );
    }
  }

  Map<String, dynamic>? get _riwayatHariIni {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    for (final item in widget.riwayatList) {
      if (item is Map && formatTanggal(item['tanggal']) == todayStr) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  String _formatTanggalHariIniIndo() {
    const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const namaBulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final now = DateTime.now();
    return '${namaHari[now.weekday - 1]}, ${now.day} ${namaBulan[now.month - 1]} ${now.year}';
  }

  String _hitungDurasiKerjaHariIni() {
    final item = _riwayatHariIni;
    if (item == null) return '0j 00m';
    final jamMasukStr = (item['jam_Masuk'] ?? '').toString().trim();
    if (jamMasukStr.isEmpty) return '0j 00m';

    final jamKeluarStr = (item['jam_Keluar'] ?? '').toString().trim();
    final masukDetik = timeToSeconds(jamMasukStr);

    int keluarDetik;
    if (jamKeluarStr.isNotEmpty) {
      keluarDetik = timeToSeconds(jamKeluarStr);
    } else {
      final now = DateTime.now();
      keluarDetik = (now.hour * 3600) + (now.minute * 60) + now.second;
    }

    final diff = keluarDetik - masukDetik;
    if (diff <= 0) return '0j 00m';

    final jam = diff ~/ 3600;
    final menit = (diff % 3600) ~/ 60;
    return '${jam}j ${menit.toString().padLeft(2, '0')}m';
  }

  double _hitungRasioDurasiKerja() {
    final item = _riwayatHariIni;
    if (item == null) return 0.0;
    final jamMasukStr = (item['jam_Masuk'] ?? '').toString().trim();
    if (jamMasukStr.isEmpty) return 0.0;

    final jamKeluarStr = (item['jam_Keluar'] ?? '').toString().trim();
    final masukDetik = timeToSeconds(jamMasukStr);

    int keluarDetik;
    if (jamKeluarStr.isNotEmpty) {
      keluarDetik = timeToSeconds(jamKeluarStr);
    } else {
      final now = DateTime.now();
      keluarDetik = (now.hour * 3600) + (now.minute * 60) + now.second;
    }

    final diff = keluarDetik - masukDetik;
    if (diff <= 0) return 0.0;

    return (diff / 30600.0).clamp(0.0, 1.0);
  }

  Map<String, dynamic> _hitungStatistikMingguIni() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final datesInWeek = <String>[];
    for (int i = 0; i < 5; i++) {
      final d = monday.add(Duration(days: i));
      datesInWeek.add(DateFormat('yyyy-MM-dd').format(d));
    }

    int hadir = 0;
    int izin = 0;
    int sakit = 0;

    for (final item in widget.riwayatList) {
      if (item is! Map) continue;
      final tgl = formatTanggal(item['tanggal']);
      if (datesInWeek.contains(tgl)) {
        final st = getStatusLabel(Map<dynamic, dynamic>.from(item)).toLowerCase();
        if (st.contains('hadir') || st.contains('terlambat') || st.contains('lembur')) {
          hadir++;
        } else if (st.contains('izin')) {
          izin++;
        } else if (st.contains('sakit')) {
          sakit++;
        }
      }
    }

    final percentage = (hadir / 5.0 * 100.0).clamp(0.0, 100.0);
    return {
      'hadir': hadir,
      'izin': izin,
      'sakit': sakit,
      'persen': percentage,
    };
  }

  void _showAturanJabatanModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = context.isDark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF035397).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const AppIcon.duotone(
                      SolarIconsBoldDuotone.bookBookmark,
                      color: Color(0xFFE8630A),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ketentuan Jabatan $_jabatanKaryawan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF001E6C),
                          ),
                        ),
                        Text(
                          _isJabatanWajibKantor ? 'Kelompok 1 (Wajib Kantor)' : 'Kelompok 2 (Fleksibel)',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildRuleRow(
                      SolarIconsBoldDuotone.clockCircle,
                      'Jam Kerja Kantor',
                      '${widget.jamMasukKantor} WIB s/d ${widget.jamPulangKantor} WIB (${widget.statusKerjaKantor}).',
                    ),
                    const Divider(height: 20),
                    _buildRuleRow(
                      _isJabatanWajibKantor
                          ? SolarIconsBoldDuotone.mapPoint
                          : SolarIconsBoldDuotone.buildings,
                      'Lokasi Presensi',
                      _isJabatanWajibKantor
                          ? 'Wajib di lokasi kantor PT VIFFX Malang (Maksimal radius ${widget.maksRadiusMeter.round()} meter).'
                          : 'Fleksibel: dapat melakukan presensi di dalam kantor maupun di luar kantor.',
                    ),
                    const Divider(height: 20),
                    _buildRuleRow(
                      SolarIconsBoldDuotone.dangerTriangle,
                      'Keterlambatan & Pulang Cepat',
                      _isJabatanWajibKantor
                          ? 'Wajib menyertakan alasan dan memerlukan persetujuan (Approval) dari Admin.'
                          : 'Wajib masuk ≤ ${widget.jamMasukKantor} dan pulang ≥ ${widget.jamPulangKantor}.',
                    ),
                    const Divider(height: 20),
                    _buildRuleRow(
                      SolarIconsBoldDuotone.alarm,
                      'Ketentuan Lembur',
                      'Dihitung jika pulang lebih dari 1 jam setelah jam pulang resmi (> ${timeToSeconds(widget.jamPulangKantor) ~/ 3600 + 1}:00 WIB).',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF001E6C),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('TUTUP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRuleRow(SolarIconData icon, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon.duotone(
          icon,
          size: 18,
          color: const Color(0xFFE8630A),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickMenuItem({
    required SolarIconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = context.isDark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: AppIcon.duotone(
                  icon,
                  color: context.fg(iconColor),
                  size: 19,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF001E6C),
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textTitle = isDark ? Colors.white : const Color(0xFF001E6C);

    final fotoProfilUrl = getFotoUrl(
      widget.profilKaryawan['foto_wajah'] ??
          widget.profilKaryawan['foto_Wajah'] ??
          widget.profilKaryawan['data_wajah'] ??
          widget.profilKaryawan['data_Wajah'],
    );

    final hariIni = _riwayatHariIni;
    final jamMasuk = (hariIni?['jam_Masuk'] ?? '').toString().trim();
    final jamKeluar = (hariIni?['jam_Keluar'] ?? '').toString().trim();
    final bool sudahMasuk = jamMasuk.isNotEmpty;
    final bool sudahPulang = jamKeluar.isNotEmpty;

    final durasiKerjaStr = _hitungDurasiKerjaHariIni();
    final rasioDurasi = _hitungRasioDurasiKerja();
    final statMinggu = _hitungStatistikMingguIni();

    return RefreshIndicator(
      onRefresh: widget.onRefreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildKaryawanTabHeader(
              bottomPadding: 54,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFFCD900),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _waktuRealTime.isNotEmpty ? _waktuRealTime.split('•').last.trim() : 'VIFFX',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      const ThemeToggle(onColoredBar: true),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: widget.onBukaMenuProfil,
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3),
                                    width: 2.5,
                                  ),
                                ),
                                child: ClipOval(
                                  child: fotoProfilUrl != null
                                      ? Image.network(
                                          fotoProfilUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => const Center(
                                            child: AppIcon.duotone(
                                              SolarIconsBoldDuotone.userCircle,
                                              color: Color(0xFFE8630A),
                                              size: 26,
                                            ),
                                          ),
                                        )
                                      : const Center(
                                          child: AppIcon.duotone(
                                            SolarIconsBoldDuotone.userCircle,
                                            color: Color(0xFFE8630A),
                                            size: 26,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    text: TextSpan(
                                      text: 'Halo, ',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: (widget.profilKaryawan['nama'] ?? 'Karyawan').toString().split(' ').first,
                                          style: const TextStyle(color: Color(0xFFE8630A)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$_jabatanKaryawan • PT Victory Cabang Malang',
                                    style: const TextStyle(
                                      color: Color(0xFFDBEAFE),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Pengaturan',
                        icon: const AppIcon.duotone(
                          SolarIconsBoldDuotone.settings,
                          color: Colors.white,
                          size: 21,
                        ),
                        onPressed: widget.onBukaPengaturan,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -36),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: cardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF001E6C).withValues(alpha: isDark ? 0.35 : 0.14),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Builder(
                            builder: (ctx) {
                              final now = DateTime.now();
                              final bool isAkhirPekan = !widget.izinkanTestingAkhirPekan &&
                                  (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday);
                              final String statusHariText = isAkhirPekan ? 'Libur Akhir Pekan' : 'Hari Kerja';
                              final Color statusHariColor =
                                  isAkhirPekan ? const Color(0xFFE8630A) : const Color(0xFF035397);

                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: statusHariColor.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: statusHariColor.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: statusHariColor,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      statusHariText,
                                      style: TextStyle(
                                        color: statusHariColor,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFCD900),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _formatTanggalHariIniIndo(),
                                  style: const TextStyle(
                                    color: Color(0xFF001E6C),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${widget.jamMasukKantor} - ${widget.jamPulangKantor}',
                                  style: const TextStyle(
                                    color: Color(0xFF001E6C),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _isLoading ? null : submitPresensiMasuk,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: sudahMasuk
                                      ? const Color(0xFF035397).withValues(alpha: 0.08)
                                      : const Color(0xFFFFF5EE),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: sudahMasuk ? const Color(0xFF035397) : const Color(0xFFE8630A),
                                    width: 1.5,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: sudahMasuk ? const Color(0xFF035397) : const Color(0xFFE8630A),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Center(
                                            child: AppIcon.duotone(
                                              SolarIconsBoldDuotone.faceScanSquare,
                                              color: Colors.white,
                                              secondaryColor: Color(0xFFFCD900),
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: sudahMasuk
                                                ? const Color(0xFF035397).withValues(alpha: 0.15)
                                                : const Color(0xFFE8630A).withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            sudahMasuk ? 'Sudah Scan' : 'Belum Scan',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: sudahMasuk ? const Color(0xFF035397) : const Color(0xFFE8630A),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'CHECK IN',
                                      style: TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      sudahMasuk ? '$jamMasuk WIB' : '--:-- WIB',
                                      style: TextStyle(
                                        color: sudahMasuk ? const Color(0xFF035397) : const Color(0xFFE8630A),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: GestureDetector(
                              onTap: _isLoading ? null : submitPresensiPulang,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: sudahPulang
                                      ? const Color(0xFF001E6C).withValues(alpha: 0.08)
                                      : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: sudahPulang ? const Color(0xFF001E6C) : cardBorder,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: sudahPulang
                                                ? const Color(0xFF001E6C)
                                                : const Color(0xFF94A3B8),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Center(
                                            child: AppIcon.duotone(
                                              SolarIconsBoldDuotone.faceScanSquare,
                                              color: Colors.white,
                                              secondaryColor: Color(0xFFFCD900),
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: sudahPulang
                                                ? const Color(0xFF001E6C).withValues(alpha: 0.15)
                                                : const Color(0xFFE2E8F0),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            sudahPulang ? 'Sudah Scan' : 'Belum Scan',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: sudahPulang ? const Color(0xFF001E6C) : const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'CHECK OUT',
                                      style: TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      sudahPulang ? '$jamKeluar WIB' : '--:-- WIB',
                                      style: TextStyle(
                                        color: sudahPulang ? const Color(0xFF001E6C) : const Color(0xFF94A3B8),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Durasi Kerja Hari Ini',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '$durasiKerjaStr / 8j 30m',
                                style: const TextStyle(
                                  color: Color(0xFF035397),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: rasioDurasi,
                              minHeight: 7,
                              backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF035397)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -22),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Menu Cepat',
                      style: TextStyle(
                        color: textTitle,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.95,
                      children: [
                        _buildQuickMenuItem(
                          icon: SolarIconsBoldDuotone.calendarMark,
                          iconBg: const Color(0xFFE8630A).withValues(alpha: 0.12),
                          iconColor: const Color(0xFFE8630A),
                          label: 'Riwayat Absen',
                          onTap: () => widget.onNavigateTab(2),
                        ),
                        _buildQuickMenuItem(
                          icon: SolarIconsBoldDuotone.documentAdd,
                          iconBg: const Color(0xFFFCD900).withValues(alpha: 0.24),
                          iconColor: const Color(0xFFE8630A),
                          label: 'Ajukan Izin',
                          onTap: () => widget.onNavigateTab(1, subTabIzin: 0),
                        ),
                        _buildQuickMenuItem(
                          icon: SolarIconsBoldDuotone.clipboardCheck,
                          iconBg: const Color(0xFFE8630A).withValues(alpha: 0.12),
                          iconColor: const Color(0xFFE8630A),
                          label: 'Riwayat Izin',
                          onTap: () => widget.onNavigateTab(1, subTabIzin: 1),
                        ),
                        _buildQuickMenuItem(
                          icon: SolarIconsBoldDuotone.clockCircle,
                          iconBg: const Color(0xFFFCD900).withValues(alpha: 0.25),
                          iconColor: const Color(0xFFE8630A),
                          label: 'Riwayat Lembur',
                          onTap: () => widget.onNavigateTab(2, filterStatusRiwayat: 'Lembur'),
                        ),
                        _buildQuickMenuItem(
                          icon: SolarIconsBoldDuotone.calendarMinimalistic,
                          iconBg: const Color(0xFFDC2626).withValues(alpha: 0.12),
                          iconColor: const Color(0xFFDC2626),
                          label: 'Riwayat Alpha',
                          onTap: () => widget.onNavigateTab(2, filterStatusRiwayat: 'Alpha'),
                        ),
                        _buildQuickMenuItem(
                          icon: SolarIconsBoldDuotone.bookBookmark,
                          iconBg: const Color(0xFFE8630A).withValues(alpha: 0.12),
                          iconColor: const Color(0xFFE8630A),
                          label: 'Aturan Jabatan',
                          onTap: _showAturanJabatanModal,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ringkasan Minggu Ini',
                          style: TextStyle(
                            color: textTitle,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => widget.onNavigateTab(2),
                          child: const Text(
                            'Detail',
                            style: TextStyle(
                              color: Color(0xFF035397),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 72,
                            height: 72,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(72, 72),
                                  painter: DonutChartPainter(
                                    percentage: (statMinggu['persen'] as num).toDouble(),
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${(statMinggu['persen'] as num).round()}%',
                                      style: TextStyle(
                                        color: textTitle,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const Text(
                                      'Hadir',
                                      style: TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Periode Kerja 5 Hari (Sen – Jum)',
                                  style: TextStyle(
                                    color: textTitle,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: cardBorder),
                                        ),
                                        child: Column(
                                          children: [
                                            const Text('Hadir', style: TextStyle(color: Color(0xFF64748B), fontSize: 10)),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${statMinggu['hadir']}',
                                              style: TextStyle(color: textTitle, fontSize: 13, fontWeight: FontWeight.w800),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8630A).withValues(alpha: 0.10),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: const Color(0xFFE8630A).withValues(alpha: 0.25)),
                                        ),
                                        child: Column(
                                          children: [
                                            const Text('Izin', style: TextStyle(color: Color(0xFFE8630A), fontSize: 10)),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${statMinggu['izin']}',
                                              style: const TextStyle(color: Color(0xFFE8630A), fontSize: 13, fontWeight: FontWeight.w800),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFCD900).withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: const Color(0xFFFCD900).withValues(alpha: 0.60)),
                                        ),
                                        child: Column(
                                          children: [
                                            const Text('Sakit', style: TextStyle(color: Color(0xFF001E6C), fontSize: 10)),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${statMinggu['sakit']}',
                                              style: const TextStyle(color: Color(0xFF001E6C), fontSize: 13, fontWeight: FontWeight.w800),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kegiatan Presensi',
                          style: TextStyle(
                            color: textTitle,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF035397).withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Geser →',
                            style: TextStyle(
                              color: Color(0xFF035397),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cardBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: widget.riwayatList.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(20),
                              child: Center(
                                child: Text(
                                  'Belum ada riwayat kegiatan presensi.',
                                  style: TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                headingRowColor: WidgetStateProperty.all(const Color(0xFF001E6C)),
                                headingTextStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                dataTextStyle: TextStyle(color: textTitle, fontSize: 11),
                                columnSpacing: 18,
                                horizontalMargin: 12,
                                columns: const [
                                  DataColumn(label: Text('Tanggal')),
                                  DataColumn(label: Text('Masuk')),
                                  DataColumn(label: Text('Pulang')),
                                  DataColumn(label: Text('Keterangan')),
                                  DataColumn(label: Text('Status')),
                                ],
                                rows: widget.riwayatList.take(5).map((raw) {
                                  final item = Map<dynamic, dynamic>.from(raw as Map);
                                  final status = getStatusLabel(item);
                                  return DataRow(
                                    cells: [
                                      DataCell(Text(formatTanggal(item['tanggal']))),
                                      DataCell(Text((item['jam_Masuk'] ?? '-').toString())),
                                      DataCell(Text((item['jam_Keluar'] ?? '-').toString())),
                                      DataCell(Text((item['keterangan'] ?? '-').toString())),
                                      DataCell(
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: status.contains('Hadir')
                                                ? const Color(0xFF035397).withValues(alpha: 0.15)
                                                : const Color(0xFFE8630A).withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            status,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              color: status.contains('Hadir')
                                                  ? const Color(0xFF035397)
                                                  : const Color(0xFFE8630A),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
