import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/reminder_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/success_toast.dart';
import '../login_screen.dart';
import 'daftar_wajah_biometrik_page.dart';
import 'dialogs/kelola_profil_dialog.dart';
import 'dialogs/pengaturan_sheet.dart';
import 'dialogs/ubah_password_dialog.dart';
import 'karyawan_helpers.dart';
import 'tabs/pengajuan_izin_tab.dart';
import 'tabs/presensi_tab.dart';
import 'tabs/riwayat_presensi_tab.dart';

class KaryawanDashboard extends StatefulWidget {
  final Map<String, dynamic> karyawanData;
  const KaryawanDashboard({super.key, required this.karyawanData});

  @override
  State<KaryawanDashboard> createState() => _KaryawanDashboardState();
}

class _KaryawanDashboardState extends State<KaryawanDashboard> {
  int _selectedIndex = 0;
  late Map<String, dynamic> _profilKaryawan;

  double _kantorLat = -7.958585;
  double _kantorLon = 112.637174;
  static const double _maksRadiusMeter = 150.0;

  final bool _izinkanTestingAkhirPekan = false;

  int _idJadwalAktif = 1;
  String _jamMasukKantor = '08:30:00';
  String _jamPulangKantor = '17:00:00';
  String _statusKerjaKantor = 'Senin - Jumat';

  List<dynamic> _riwayatList = [];
  List<dynamic> _izinList = [];

  final GlobalKey<PresensiTabState> _presensiTabKey = GlobalKey<PresensiTabState>();
  final GlobalKey<PengajuanIzinTabState> _izinTabKey = GlobalKey<PengajuanIzinTabState>();
  final GlobalKey<RiwayatPresensiTabState> _riwayatTabKey = GlobalKey<RiwayatPresensiTabState>();

  @override
  void initState() {
    super.initState();
    _profilKaryawan = Map<String, dynamic>.from(widget.karyawanData);
    _loadData();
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

  Future<void> _loadData() async {
    try {
      final idKaryawan = _profilKaryawan['id_Karyawan'];
      final results = await Future.wait([
        ApiService.getJadwal(),
        ApiService.getRiwayatPresensi(idKaryawan),
        ApiService.getAllIzin(),
      ]);

      final jadwal = results[0];
      final riwayat = results[1];
      final semuaIzin = results[2];

      if (!mounted) return;
      setState(() {
        if (jadwal.isNotEmpty) {
          final master = jadwal.first;
          _idJadwalAktif = master['id_Jadwal'] ?? 1;
          _jamMasukKantor = (master['jam_Masuk'] ?? '08:30:00').toString();
          _jamPulangKantor =
              (master['jam_Pulang'] ?? master['jam_Keluar'] ?? '17:00:00')
                  .toString();
          _terapkanKoordinatKantor(master);
        }
        final bool isWeekend = !_izinkanTestingAkhirPekan &&
            (DateTime.now().weekday == DateTime.saturday ||
                DateTime.now().weekday == DateTime.sunday);
        _statusKerjaKantor = isWeekend ? 'Libur Akhir Pekan' : 'Hari Kerja';

        _riwayatList =
            riwayat.where((raw) => !isBarisAkhirPekanKosong(raw)).toList();
        _izinList =
            semuaIzin.where((i) => i['id_Karyawan'] == idKaryawan).toList();
      });

      await ReminderService.instance.syncSavedReminder(
        idKaryawan: idKaryawan,
        jamMasukKantor: _jamMasukKantor,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal memuat data dashboard karyawan: $e');
      }
    }
  }

  void _navigateToTab(int index, {int? subTabIzin, String? filterStatusRiwayat}) {
    setState(() => _selectedIndex = index);
    if (index == 1 && subTabIzin != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _izinTabKey.currentState?.setSubTab(subTabIzin);
      });
    }
    if (index == 2 && filterStatusRiwayat != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _riwayatTabKey.currentState?.setFilterStatus(filterStatusRiwayat);
      });
    }
  }

  void _onCenterCameraTapped() {
    if (_selectedIndex != 0) {
      setState(() => _selectedIndex = 0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _presensiTabKey.currentState?.onCenterCameraTapped();
    });
  }

  String get _jabatanKaryawan => (_profilKaryawan['jabatan'] ?? 'FP').toString().trim();

  void _bukaPendaftaranBiometrik() async {
    final res = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DaftarWajahBiometrikPage(karyawanData: _profilKaryawan),
      ),
    );

    if (res != null && mounted) {
      setState(() {
        if (res is Map<String, dynamic>) {
          _profilKaryawan = Map<String, dynamic>.from(res);
        } else {
          _profilKaryawan['data_wajah'] = 'terdaftar';
        }
        _selectedIndex = 3;
      });
      tampilkanPopupSuksesBiometrik(context);
    }
  }

  void _showEditNamaDialog() {
    showEditNamaDialog(
      context,
      profilKaryawan: _profilKaryawan,
      onProfilUpdated: (val) {
        if (mounted) setState(() => _profilKaryawan = val);
      },
    );
  }

  void _showEditEmailDialog() {
    showEditEmailDialog(
      context,
      profilKaryawan: _profilKaryawan,
      onProfilUpdated: (val) {
        if (mounted) setState(() => _profilKaryawan = val);
      },
    );
  }

  void _showEditTeleponDialog() {
    showEditTeleponDialog(
      context,
      profilKaryawan: _profilKaryawan,
      onProfilUpdated: (val) {
        if (mounted) setState(() => _profilKaryawan = val);
      },
    );
  }

  Future<void> _showUbahPasswordDialog() async {
    await showUbahPasswordDialog(
      context,
      profilKaryawan: _profilKaryawan,
    );
  }

  Future<void> _bukaPengaturanSheet() async {
    await showPengaturanSheet(
      context,
      idKaryawan: _profilKaryawan['id_Karyawan'],
      jamMasukKantor: _jamMasukKantor,
    );
  }

  Widget _buildProfilTab() {
    final isDark = context.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textTitle = isDark ? Colors.white : const Color(0xFF001E6C);

    final fotoProfilUrl = getFotoUrl(
      _profilKaryawan['foto_wajah'] ??
          _profilKaryawan['foto_Wajah'] ??
          _profilKaryawan['data_wajah'] ??
          _profilKaryawan['data_Wajah'],
    );

    final bool sudahBiometrik = (_profilKaryawan['data_wajah'] != null &&
            _profilKaryawan['data_wajah'].toString().trim().isNotEmpty) ||
        (_profilKaryawan['foto_wajah'] != null &&
            _profilKaryawan['foto_wajah'].toString().trim().isNotEmpty);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildKaryawanTabHeader(
            bottomPadding: 42,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profil Karyawan',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                Text(
                  'Kelola akun & keamanan biometrik wajah',
                  style: TextStyle(color: Color(0xFFDBEAFE), fontSize: 11.5),
                ),
              ],
            ),
          ),

          Transform.translate(
            offset: const Offset(0, -22),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF001E6C).withValues(alpha: 0.10),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF001E6C),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: ClipOval(
                        child: fotoProfilUrl != null
                            ? Image.network(
                                fotoProfilUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const AppIcon.duotone(
                                  SolarIconsBoldDuotone.userCircle,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              )
                            : const AppIcon.duotone(
                                SolarIconsBoldDuotone.userCircle,
                                color: Colors.white,
                                size: 30,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _profilKaryawan['nama'] ?? '-',
                                  style: TextStyle(color: textTitle, fontSize: 15, fontWeight: FontWeight.w800),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: _showEditNamaDialog,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF035397).withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: AppIcon.duotone(
                                    SolarIconsBoldDuotone.pen2,
                                    color: context.fg(const Color(0xFF035397)),
                                    size: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _jabatanKaryawan,
                            style: const TextStyle(color: Color(0xFFE8630A), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'ID Karyawan: ${_profilKaryawan["id_Karyawan"] ?? "-"}',
                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Transform.translate(
            offset: const Offset(0, -10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'INFORMASI KARYAWAN',
                          style: TextStyle(color: textTitle, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Email Kantor', style: TextStyle(color: Color(0xFF64748B), fontSize: 11.5)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _profilKaryawan['email'] ?? '-',
                                      style: TextStyle(color: textTitle, fontSize: 12, fontWeight: FontWeight.w700),
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: _showEditEmailDialog,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF035397).withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: AppIcon.duotone(
                                        SolarIconsBoldDuotone.pen2,
                                        color: context.fg(const Color(0xFF035397)),
                                        size: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('No. Telepon', style: TextStyle(color: Color(0xFF64748B), fontSize: 11.5)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Flexible(
                                    child: Text(
                                      (_profilKaryawan['no_Tlp'] ?? _profilKaryawan['no_hp'] ?? _profilKaryawan['telepon'] ?? '-').toString(),
                                      style: TextStyle(color: textTitle, fontSize: 12, fontWeight: FontWeight.w700),
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: _showEditTeleponDialog,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF035397).withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: AppIcon.duotone(
                                        SolarIconsBoldDuotone.pen2,
                                        color: context.fg(const Color(0xFF035397)),
                                        size: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        _buildInfoRow('Jenis Kelamin', _profilKaryawan['jenis_kelamin'] ?? 'Laki-laki'),
                        const Divider(height: 20),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text('Wajah Biometrik', style: TextStyle(color: Color(0xFF64748B), fontSize: 11.5)),
                                  if (sudahBiometrik)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFF86EFAC)),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AppIcon.duotone(
                                            SolarIconsBoldDuotone.checkCircle,
                                            color: Color(0xFF16A34A),
                                            size: 13,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Terdaftar',
                                            style: TextStyle(
                                              color: Color(0xFF16A34A),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF5EE),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: const Color(0xFFE8630A).withValues(alpha: 0.3)),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AppIcon.duotone(
                                                SolarIconsBoldDuotone.shieldCross,
                                                color: Color(0xFFE8630A),
                                                size: 12,
                                              ),
                                              SizedBox(width: 3),
                                              Text(
                                                'Belum Terdaftar',
                                                style: TextStyle(
                                                  color: Color(0xFFE8630A),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: _bukaPendaftaranBiometrik,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF001E6C),
                                              borderRadius: BorderRadius.circular(8),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFF001E6C).withValues(alpha: 0.25),
                                                  blurRadius: 6,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AppIcon.duotone(
                                                  SolarIconsBoldDuotone.faceScanSquare,
                                                  color: Color(0xFFFCD900),
                                                  size: 13,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Daftar',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w800,
                                                  ),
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
                            if (sudahBiometrik) ...[
                              const SizedBox(height: 5),
                              const Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Hubungi Admin jika diperlukan untuk mereset Biometrik Wajah!',
                                  style: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 9.5,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cardBorder),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF035397).withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const AppIcon.duotone(
                          SolarIconsBoldDuotone.keySquare,
                          color: Color(0xFFE8630A),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        'Ubah Password Akun',
                        style: TextStyle(color: textTitle, fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text(
                        'Perbarui kata sandi secara berkala',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                      ),
                      trailing: const AppIcon.duotone(
                        SolarIconsBoldDuotone.altArrowRight,
                        color: Color(0xFF64748B),
                        size: 18,
                      ),
                      onTap: _showUbahPasswordDialog,
                    ),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFDC2626)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Konfirmasi Logout'),
                            content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                                  );
                                },
                                child: const Text('Keluar'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const AppIcon.duotone(
                        SolarIconsBoldDuotone.logout2,
                        color: Color(0xFFDC2626),
                        size: 18,
                      ),
                      label: const Text('KELUAR DARI AKUN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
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

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5)),
        Text(
          value,
          style: TextStyle(color: context.isDark ? Colors.white : const Color(0xFF001E6C), fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    final pages = [
      PresensiTab(
        key: _presensiTabKey,
        profilKaryawan: _profilKaryawan,
        riwayatList: _riwayatList,
        izinList: _izinList,
        idJadwalAktif: _idJadwalAktif,
        jamMasukKantor: _jamMasukKantor,
        jamPulangKantor: _jamPulangKantor,
        statusKerjaKantor: _statusKerjaKantor,
        kantorLat: _kantorLat,
        kantorLon: _kantorLon,
        maksRadiusMeter: _maksRadiusMeter,
        izinkanTestingAkhirPekan: _izinkanTestingAkhirPekan,
        onRefreshData: _loadData,
        onNavigateTab: _navigateToTab,
        onBukaMenuProfil: () => setState(() => _selectedIndex = 3),
        onBukaPengaturan: _bukaPengaturanSheet,
      ),
      PengajuanIzinTab(
        key: _izinTabKey,
        profilKaryawan: _profilKaryawan,
        riwayatList: _riwayatList,
        izinList: _izinList,
        onRefreshData: _loadData,
      ),
      RiwayatPresensiTab(
        key: _riwayatTabKey,
        riwayatList: _riwayatList,
        onRefreshData: _loadData,
      ),
      _buildProfilTab(),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: _buildFloatingNavbar(),
    );
  }

  Widget _buildFloatingNavbar() {
    return SafeArea(
      top: false,
      bottom: true,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        height: 66,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(double.infinity, 66),
              painter: _FloatingNavbarPainter(color: const Color(0xFF001E6C)),
            ),
            Positioned.fill(
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNavItem(0, SolarIconsBoldDuotone.home2, 'Beranda'),
                        _buildNavItem(1, SolarIconsBoldDuotone.documentText, 'Ajukan Izin'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 68),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNavItem(2, SolarIconsBoldDuotone.history, 'Riwayat'),
                        _buildNavItem(3, SolarIconsBoldDuotone.user, 'Profil'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: -22,
              child: GestureDetector(
                onTap: _onCenterCameraTapped,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE8630A),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.9),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE8630A).withValues(alpha: 0.45),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: AppIcon.duotone(
                      SolarIconsBoldDuotone.faceScanCircle,
                      size: 24,
                      color: Colors.white,
                      secondaryColor: Color(0xFFFCD900),
                      fillOpacity: 0.42,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, SolarIconData icon, String label) {
    final isSelected = _selectedIndex == index;
    final Color itemColor = isSelected
        ? const Color(0xFFE8630A)
        : const Color(0xFFE8630A).withValues(alpha: 0.45);

    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon.duotone(
              icon,
              size: 22,
              color: itemColor,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: itemColor,
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingNavbarPainter extends CustomPainter {
  final Color color;
  _FloatingNavbarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = h / 2;
    final cx = w / 2;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(r, 0);
    path.lineTo(cx - 44, 0);
    path.cubicTo(cx - 36, 0, cx - 34, 4, cx - 30, 10);
    path.arcToPoint(
      Offset(cx + 30, 10),
      radius: const Radius.circular(32),
      clockwise: false,
    );
    path.cubicTo(cx + 34, 4, cx + 36, 0, cx + 44, 0);
    path.lineTo(w - r, 0);
    path.arcToPoint(
      Offset(w - r, h),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.lineTo(r, h);
    path.arcToPoint(
      Offset(r, 0),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.close();

    canvas.drawShadow(path, const Color(0xFF001E6C).withValues(alpha: 0.5), 14, false);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FloatingNavbarPainter oldDelegate) => false;
}
