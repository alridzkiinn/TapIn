import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart'
    show
        CircleLayer,
        CircleMarker,
        FlutterMap,
        MapController,
        MapOptions,
        Marker,
        MarkerLayer,
        TileLayer;
import 'package:geolocator/geolocator.dart'
    show Geolocator, LocationAccuracy, LocationPermission, LocationSettings;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/input_formatters.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/success_toast.dart';
import '../admin_helpers.dart';

class JadwalKantorTab extends StatefulWidget {
  final Map<String, dynamic> adminData;
  final String waktuRealTime;
  final TextEditingController jamMasukCtrl;
  final TextEditingController jamPulangCtrl;
  final String initialKoordinat;
  final int idJadwalMaster;
  final Future<void> Function() onRefresh;
  final VoidCallback onLogout;
  final Future<void> Function()? onJadwalSaved;

  const JadwalKantorTab({
    super.key,
    required this.adminData,
    required this.waktuRealTime,
    required this.jamMasukCtrl,
    required this.jamPulangCtrl,
    required this.initialKoordinat,
    required this.idJadwalMaster,
    required this.onRefresh,
    required this.onLogout,
    this.onJadwalSaved,
  });

  @override
  State<JadwalKantorTab> createState() => _JadwalKantorTabState();
}

class _JadwalKantorTabState extends State<JadwalKantorTab> {
  final TextEditingController _cariAlamatPetaCtrl = TextEditingController();
  final MapController _mapController = MapController();
  late LatLng _posisiPinKantor;
  late String _koordinatTersimpan;
  String _alamatPinKantor = 'Lokasi kantor saat ini';
  bool _isSearchingMap = false;
  bool _isSavingJadwal = false;

  String? _errJamMasuk;
  String? _errJamPulang;
  String? _alertJadwalMsg;
  int _shakeJadwalKey = 0;

  @override
  void initState() {
    super.initState();
    _koordinatTersimpan = widget.initialKoordinat.isNotEmpty
        ? widget.initialKoordinat
        : kKoordinatDefaultKantor;
    _posisiPinKantor =
        parseKoordinat(_koordinatTersimpan) ??
        const LatLng(-7.958585, 112.637174);
    _ambilNamaJalanDariKoordinat(_posisiPinKantor);
  }

  @override
  void didUpdateWidget(covariant JadwalKantorTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialKoordinat != oldWidget.initialKoordinat &&
        widget.initialKoordinat.isNotEmpty) {
      final titikDb = parseKoordinat(widget.initialKoordinat);
      if (titikDb != null) {
        _koordinatTersimpan = widget.initialKoordinat;
        _posisiPinKantor = titikDb;
        try {
          _mapController.move(titikDb, 17.0);
        } catch (_) {}
        _ambilNamaJalanDariKoordinat(titikDb);
      }
    }
  }

  @override
  void dispose() {
    _cariAlamatPetaCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  String get _titikKoordinatText =>
      '${_posisiPinKantor.latitude.toStringAsFixed(6)}, ${_posisiPinKantor.longitude.toStringAsFixed(6)}';

  void _setPinKantorBaru(LatLng titik, {bool pindahkanKamera = true}) {
    setState(() => _posisiPinKantor = titik);
    if (pindahkanKamera) {
      try {
        _mapController.move(titik, 17.0);
      } catch (_) {}
    }
    _ambilNamaJalanDariKoordinat(titik);
  }

  Future<void> _ambilNamaJalanDariKoordinat(LatLng titik) async {
    try {
      final res = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=${titik.latitude}&lon=${titik.longitude}',
        ),
        headers: {'User-Agent': 'PresensiVIFFXApp/1.0'},
      );
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        setState(() {
          _alamatPinKantor = (data['display_name'] ?? 'Lokasi terpilih di peta')
              .toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _cariLokasiDiPeta() async {
    final q = _cariAlamatPetaCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() => _isSearchingMap = true);
    try {
      final res = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(q)}&limit=1',
        ),
        headers: {'User-Agent': 'PresensiVIFFXApp/1.0'},
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        final List hasil = jsonDecode(res.body);
        if (hasil.isNotEmpty) {
          final lat = double.parse(hasil.first['lat'].toString());
          final lon = double.parse(hasil.first['lon'].toString());
          setState(() {
            _alamatPinKantor = (hasil.first['display_name'] ?? q).toString();
          });
          _setPinKantorBaru(LatLng(lat, lon));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Lokasi tidak ditemukan. Coba kata kunci jalan/kota yang lebih spesifik.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mencari lokasi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearchingMap = false);
    }
  }

  Future<void> _gunakanPosisiGpsAdmin() async {
    setState(() => _isSearchingMap = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      _setPinKantorBaru(LatLng(pos.latitude, pos.longitude));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil GPS: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearchingMap = false);
    }
  }

  Future<void> _pilihWaktu(
    TextEditingController controller,
    bool isMasuk,
  ) async {
    final parts = controller.text.split(':');
    final parsedHour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 8 : 8;
    final parsedMin = parts.length > 1 ? int.tryParse(parts[1]) ?? 30 : 30;

    final initialTime = TimeOfDay(
      hour: (parsedHour >= 0 && parsedHour <= 23) ? parsedHour : 8,
      minute: (parsedMin >= 0 && parsedMin <= 59) ? parsedMin : 0,
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      setState(() {
        controller.text = '$hh:$mm:00';
        if (isMasuk) {
          _errJamMasuk = null;
        } else {
          _errJamPulang = null;
        }
        _alertJadwalMsg = null;
      });
    }
  }

  Future<void> _simpanMasterJadwal() async {
    final errMasuk = cekValidasiJamKantor(
      widget.jamMasukCtrl.text,
      'Jam Masuk Kantor',
    );
    final errPulang = cekValidasiJamKantor(
      widget.jamPulangCtrl.text,
      'Jam Pulang Kantor',
    );
    final firstErr = errMasuk ?? errPulang;

    if (firstErr != null) {
      setState(() {
        _errJamMasuk = errMasuk;
        _errJamPulang = errPulang;
        _alertJadwalMsg = firstErr;
        _shakeJadwalKey++;
      });
      return;
    }

    final jamMasukFormatted = normalisasiFormatJam(widget.jamMasukCtrl.text);
    final jamPulangFormatted = normalisasiFormatJam(widget.jamPulangCtrl.text);

    if (jamMasukFormatted.compareTo(jamPulangFormatted) >= 0) {
      setState(() {
        _errJamMasuk = null;
        _errJamPulang =
            'Ditolak! Jam Pulang ($jamPulangFormatted) harus lebih akhir dari Jam Masuk ($jamMasukFormatted)!';
        _alertJadwalMsg = _errJamPulang;
        _shakeJadwalKey++;
      });
      return;
    }

    final titikBaru = _titikKoordinatText;
    final lokasiBerubah =
        parseKoordinat(_koordinatTersimpan) == null ||
        _koordinatTersimpan.replaceAll(' ', '') !=
            titikBaru.replaceAll(' ', '');
    if (lokasiBerubah) {
      final lanjut = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ubah Lokasi Kantor?'),
          content: Text(
            'Titik lokasi kantor akan diubah menjadi:\n$titikBaru\n\n'
            '$_alamatPinKantor\n\n'
            'Perubahan langsung berlaku untuk presensi seluruh karyawan (radius ${kRadiusKantorMeter.round()} meter).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ya, Simpan'),
            ),
          ],
        ),
      );
      if (lanjut != true || !mounted) return;
    }

    setState(() {
      _errJamMasuk = null;
      _errJamPulang = null;
      _alertJadwalMsg = null;
      widget.jamMasukCtrl.text = jamMasukFormatted;
      widget.jamPulangCtrl.text = jamPulangFormatted;
      _isSavingJadwal = true;
    });

    try {
      final res = await http.put(
        Uri.parse('${ApiService.baseUrl}/admin/jadwal/${widget.idJadwalMaster}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_Admin': widget.adminData['id_Admin'],
          'jam_Masuk': jamMasukFormatted,
          'jam_Pulang': jamPulangFormatted,
          'titik_koordinat': titikBaru,
        }),
      );

      if (widget.onJadwalSaved != null) {
        await widget.onJadwalSaved!();
      }
      if (!mounted) return;
      final msg =
          jsonDecode(res.body)['message'] ??
          'Jadwal kerja & lokasi kantor berhasil diperbarui!';

      if (res.statusCode == 200) {
        showAutoCloseSuccessPopup(context, msg);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingJadwal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tampilJamMasuk = widget.jamMasukCtrl.text.trim().isEmpty
        ? '00:00:00'
        : (cekValidasiJamKantor(widget.jamMasukCtrl.text, '') == null
            ? normalisasiFormatJam(widget.jamMasukCtrl.text)
            : 'INVALID');
    final tampilJamPulang = widget.jamPulangCtrl.text.trim().isEmpty
        ? '00:00:00'
        : (cekValidasiJamKantor(widget.jamPulangCtrl.text, '') == null
            ? normalisasiFormatJam(widget.jamPulangCtrl.text)
            : 'INVALID');

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF001E6C),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned(
                  right: -40,
                  top: -40,
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF035397).withValues(alpha: 0.4),
                    ),
                  ),
                ),
                Positioned(
                  right: 35,
                  bottom: -35,
                  child: Container(
                    width: 95,
                    height: 95,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF035397).withValues(alpha: 0.25),
                    ),
                  ),
                ),

                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 52),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jadwal Kantor',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Master SOP jam kerja & lokasi geofencing',
                                  style: TextStyle(
                                    color: Colors.blue.shade100.withValues(
                                      alpha: 0.85,
                                    ),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Row(
                            children: [
                              InkWell(
                                onTap: () async {
                                  await widget.onRefresh();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Data jadwal kantor berhasil disinkronkan!',
                                        ),
                                        duration: Duration(seconds: 2),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF035397)
                                        .withValues(alpha: 0.65),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.15,
                                      ),
                                    ),
                                  ),
                                  child: const Center(
                                    child: AppIcon(
                                      'refresh',
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              if (MediaQuery.of(context).size.width < 800) ...[
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: widget.onLogout,
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFF035397)
                                          .withValues(alpha: 0.65),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.15,
                                        ),
                                      ),
                                    ),
                                    child: const Center(
                                      child: AppIcon(
                                        'log-out',
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              ],
            ),
          ),

          Transform.translate(
            offset: const Offset(0, -36),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF001E6C),
                          Color(0xFF00288A),
                          Color(0xFF035397),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF001E6C)
                              .withValues(alpha: 0.28),
                          blurRadius: 34,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Positioned(
                          right: -25,
                          top: -25,
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -30,
                          bottom: -30,
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFCD900)
                                  .withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4ADE80)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFF4ADE80)
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Center(
                                  child: AppIcon(
                                    'shield-check',
                                    size: 24,
                                    color: Color(0xFF4ADE80),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'MASTER JAM KERJA SOP KANTOR',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Berlaku Otomatis Senin s/d Jumat (Sabtu & Minggu Libur)',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.blue.shade100.withValues(
                                    alpha: 0.85,
                                  ),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Divider(
                                color: Colors.white.withValues(alpha: 0.15),
                                height: 1,
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          'JAM MASUK SOP',
                                          style: TextStyle(
                                            color: Colors.blue.shade100
                                                .withValues(alpha: 0.8),
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tampilJamMasuk,
                                          style: TextStyle(
                                            color: tampilJamMasuk == 'INVALID'
                                                ? const Color(0xFFEF4444)
                                                : const Color(0xFF4ADE80),
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 38,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          'JAM PULANG SOP',
                                          style: TextStyle(
                                            color: Colors.blue.shade100
                                                .withValues(alpha: 0.8),
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tampilJamPulang,
                                          style: TextStyle(
                                            color: tampilJamPulang == 'INVALID'
                                                ? const Color(0xFFEF4444)
                                                : const Color(0xFFFCD900),
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ],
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

                  const SizedBox(height: 14),

                  TweenAnimationBuilder<double>(
                    key: ValueKey('shake_jadwal_$_shakeJadwalKey'),
                    tween: Tween<double>(
                      begin: 0.0,
                      end: _shakeJadwalKey > 0 ? 1.0 : 0.0,
                    ),
                    duration: const Duration(milliseconds: 450),
                    builder: (context, value, childWidget) {
                      final double offset = _shakeJadwalKey == 0
                          ? 0.0
                          : (1.0 - value) * 10.0 * math.sin(value * 18.85);
                      return Transform.translate(
                        offset: Offset(offset, 0),
                        child: childWidget,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.isDark
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: context.isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F6FC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFF035397)
                                        .withValues(alpha: 0.15),
                                  ),
                                ),
                                child: const Center(
                                  child: AppIcon(
                                    'clock',
                                    size: 16,
                                    color: Color(0xFF035397),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Ubah Ketetapan Jam Kerja Kantor',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: context.isDark
                                            ? Colors.white
                                            : const Color(0xFF001E6C),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Format 24 jam (HH:MM:SS) atau pilih melalui ikon jam',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          if (_alertJadwalMsg != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFFCA5A5),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const AppIcon(
                                    'alert-circle',
                                    color: Color(0xFFDC2626),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _alertJadwalMsg!,
                                      style: const TextStyle(
                                        color: Color(0xFF991B1B),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 14),

                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: context.isDark
                                      ? const Color(0xFF0F172A)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _errJamMasuk != null
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFCBD5E1),
                                    width: 1.5,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF0F6FC),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Center(
                                        child: AppIcon(
                                          'log-in',
                                          size: 16,
                                          color: Color(0xFF035397),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text(
                                            'Jam Masuk Kantor (HH:MM:SS)',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF035397),
                                            ),
                                          ),
                                          TextField(
                                            controller: widget.jamMasukCtrl,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              SixDigitTimeInputFormatter(),
                                            ],
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: context.isDark
                                                  ? Colors.white
                                                  : const Color(0xFF001E6C),
                                              letterSpacing: 0.5,
                                            ),
                                            onChanged: (v) {
                                              setState(() {
                                                _errJamMasuk =
                                                    cekValidasiJamKantor(
                                                      v,
                                                      'Jam Masuk Kantor',
                                                    );
                                                _alertJadwalMsg =
                                                    _errJamMasuk ??
                                                    _errJamPulang;
                                              });
                                            },
                                            decoration: InputDecoration(
                                              isDense: true,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 4,
                                                  ),
                                              border: InputBorder.none,
                                              hintText: '00:00:00',
                                              hintStyle: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    (context.isDark
                                                            ? Colors.white
                                                            : const Color(
                                                                0xFF001E6C,
                                                              ))
                                                        .withValues(
                                                          alpha: 0.35,
                                                        ),
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () =>
                                          _pilihWaktu(widget.jamMasukCtrl, true),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF5EE),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Center(
                                          child: AppIcon(
                                            'clock',
                                            size: 16,
                                            color: Color(0xFFE8630A),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Padding(
                                padding: const EdgeInsets.only(left: 4.0),
                                child: Text(
                                  _errJamMasuk ??
                                      'Ketik 6 digit angka (000000 s/d 235959)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: _errJamMasuk != null
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: _errJamMasuk != null
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: context.isDark
                                      ? const Color(0xFF0F172A)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _errJamPulang != null
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFCBD5E1),
                                    width: 1.5,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF5EE),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Center(
                                        child: AppIcon(
                                          'log-out',
                                          size: 16,
                                          color: Color(0xFFE8630A),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text(
                                            'Jam Pulang Kantor (HH:MM:SS)',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF035397),
                                            ),
                                          ),
                                          TextField(
                                            controller: widget.jamPulangCtrl,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              SixDigitTimeInputFormatter(),
                                            ],
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: context.isDark
                                                  ? Colors.white
                                                  : const Color(0xFF001E6C),
                                              letterSpacing: 0.5,
                                            ),
                                            onChanged: (v) {
                                              setState(() {
                                                _errJamPulang =
                                                    cekValidasiJamKantor(
                                                      v,
                                                      'Jam Pulang Kantor',
                                                    );
                                                _alertJadwalMsg =
                                                    _errJamMasuk ??
                                                    _errJamPulang;
                                              });
                                            },
                                            decoration: InputDecoration(
                                              isDense: true,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 4,
                                                  ),
                                              border: InputBorder.none,
                                              hintText: '00:00:00',
                                              hintStyle: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    (context.isDark
                                                            ? Colors.white
                                                            : const Color(
                                                                0xFF001E6C,
                                                              ))
                                                        .withValues(
                                                          alpha: 0.35,
                                                        ),
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () =>
                                          _pilihWaktu(widget.jamPulangCtrl, false),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF5EE),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Center(
                                          child: AppIcon(
                                            'clock',
                                            size: 16,
                                            color: Color(0xFFE8630A),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Padding(
                                padding: const EdgeInsets.only(left: 4.0),
                                child: Text(
                                  _errJamPulang ??
                                      'Ketik 6 digit angka (000000 s/d 235959)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: _errJamPulang != null
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: _errJamPulang != null
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? const Color(0xFF1E293B)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: context.isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF5EE),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFE8630A)
                                            .withValues(alpha: 0.25),
                                      ),
                                    ),
                                    child: const Center(
                                      child: AppIcon(
                                        'map-pin',
                                        size: 16,
                                        color: Color(0xFFE8630A),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Lokasi Kantor (Radius ${kRadiusKantorMeter.round()} m)',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: context.isDark
                                            ? Colors.white
                                            : const Color(0xFF001E6C),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F6FC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF035397)
                                      .withValues(alpha: 0.2),
                                ),
                              ),
                              child: const Text(
                                'FP & Asman',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF035397),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Ketuk peta untuk memindahkan pin kantor, atau cari nama jalan/gedung. '
                          'Dipakai sebagai pusat area presensi karyawan FP & Asman.',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: context.isDark
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: context.isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: TextField(
                                  controller: _cariAlamatPetaCtrl,
                                  textInputAction: TextInputAction.search,
                                  onSubmitted: (_) => _cariLokasiDiPeta(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: context.isDark
                                        ? Colors.white
                                        : const Color(0xFF001E6C),
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'Cari jalan / gedung...',
                                    hintStyle: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.normal,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    prefixIcon: Padding(
                                      padding: EdgeInsets.all(12),
                                      child: AppIcon(
                                        'search',
                                        size: 16,
                                        color: Color(0xFF035397),
                                      ),
                                    ),
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 12,
                                    ),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF001E6C),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: _isSearchingMap
                                  ? null
                                  : _cariLokasiDiPeta,
                              child: const Text(
                                'Cari',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        InkWell(
                          onTap: _isSearchingMap
                              ? null
                              : _gunakanPosisiGpsAdmin,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F6FC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF035397)
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const AppIcon(
                                  'map-pin',
                                  size: 16,
                                  color: Color(0xFFE8630A),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _isSearchingMap
                                      ? 'Memproses...'
                                      : 'Gunakan Posisi GPS Saya',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF001E6C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            height: 280,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: context.isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFCBD5E1),
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Stack(
                              children: [
                                FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: _posisiPinKantor,
                                    initialZoom: 17.0,
                                    onTap: (tapPosition, point) =>
                                        _setPinKantorBaru(
                                          point,
                                          pindahkanKamera: false,
                                        ),
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName:
                                          'com.viffx.presensi',
                                    ),
                                    CircleLayer(
                                      circles: [
                                        CircleMarker(
                                          point: _posisiPinKantor,
                                          radius: kRadiusKantorMeter,
                                          useRadiusInMeter: true,
                                          color: const Color(0xFF035397)
                                              .withValues(alpha: 0.16),
                                          borderColor: const Color(0xFF035397),
                                          borderStrokeWidth: 2,
                                        ),
                                      ],
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          point: _posisiPinKantor,
                                          width: 50,
                                          height: 50,
                                          alignment: Alignment.topCenter,
                                          child: const AppIcon.duotone(
                                            SolarIconsBoldDuotone.mapPoint,
                                            color: Color(0xFFE8630A),
                                            size: 40,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),

                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.95,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.08,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFF035397),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Radius ${kRadiusKantorMeter.round()} m',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF001E6C),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                Positioned(
                                  bottom: 12,
                                  right: 12,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () => _mapController.move(
                                          _mapController.camera.center,
                                          _mapController.camera.zoom + 1,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFE2E8F0),
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.12,
                                                ),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: const Center(
                                            child: AppIcon.duotone(
                                              SolarIconsBoldDuotone.addCircle,
                                              size: 18,
                                              color: Color(0xFFE8630A),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () => _mapController.move(
                                          _mapController.camera.center,
                                          _mapController.camera.zoom - 1,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFE2E8F0),
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.12,
                                                ),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: const Center(
                                            child: AppIcon.duotone(
                                              SolarIconsBoldDuotone.minusCircle,
                                              size: 18,
                                              color: Color(0xFFE8630A),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F6FC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF035397)
                                  .withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const AppIcon.duotone(
                                    SolarIconsBoldDuotone.gps,
                                    size: 15,
                                    color: Color(0xFFE8630A),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Titik Terpilih: $_titikKoordinatText',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11.5,
                                        color: Color(0xFF001E6C),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF334155),
                                    height: 1.35,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: 'Alamat: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF001E6C),
                                      ),
                                    ),
                                    TextSpan(text: _alamatPinKantor),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF001E6C),
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shadowColor: const Color(0xFF001E6C)
                                  .withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _isSavingJadwal
                                ? null
                                : _simpanMasterJadwal,
                            icon: const AppIcon(
                              'save',
                              size: 16,
                              color: Color(0xFFFCD900),
                            ),
                            label: Text(
                              _isSavingJadwal
                                  ? 'MENYIMPAN...'
                                  : 'SIMPAN JAM KERJA & LOKASI KANTOR',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
