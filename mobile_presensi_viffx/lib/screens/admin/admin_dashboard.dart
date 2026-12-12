import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import 'admin_helpers.dart';
import 'tabs/laporan_realtime_tab.dart';
import 'tabs/jadwal_kantor_tab.dart';
import 'tabs/kelola_akun_tab.dart';
import 'tabs/approval_izin_tab.dart';
import 'tabs/rekap_ekspor_tab.dart';

class AdminDashboard extends StatefulWidget {
  final Map<String, dynamic> adminData;
  const AdminDashboard({super.key, required this.adminData});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  String? _approvalFilterStatus;

  List<dynamic> _karyawanList = [];
  List<dynamic> _jadwalList = [];
  List<dynamic> _izinList = [];
  List<dynamic> _presensiList = [];

  Timer? _clockTimer;
  String _waktuRealTime = '';

  final GlobalKey<KelolaAkunTabState> _kelolaAkunKey =
      GlobalKey<KelolaAkunTabState>();
  final TextEditingController _jamMasukCtrl = TextEditingController(
    text: '08:30:00',
  );
  final TextEditingController _jamPulangCtrl = TextEditingController(
    text: '17:00:00',
  );
  int _idJadwalMaster = 1;
  String _koordinatTersimpan = kKoordinatDefaultKantor;

  bool _isBarisAkhirPekanKosong(dynamic raw) => isBarisAkhirPekanKosong(raw);
  void _showLogoutSheet(BuildContext context) => showLogoutSheet(context);

  @override
  void initState() {
    super.initState();
    _updateWaktuRealTime();
    _clockTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateWaktuRealTime(),
    );
    _refreshAll();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _jamMasukCtrl.dispose();
    _jamPulangCtrl.dispose();
    super.dispose();
  }

  void _updateWaktuRealTime() {
    if (!mounted) return;
    setState(() {
      _waktuRealTime = formatWaktuRealTime(DateTime.now());
    });
  }

  Future<void> _refreshAll() async {
    try {
      final results = await Future.wait([
        ApiService.getKaryawan(),
        ApiService.getJadwal(),
        ApiService.getAllIzin(),
        ApiService.getAllPresensi(),
      ]);

      final karyawan = results[0];
      final jadwal = results[1];
      final izin = results[2];
      final presensi = results[3];

      if (!mounted) return;
      setState(() {
        _karyawanList = karyawan;
        _jadwalList = jadwal;
        _izinList = izin;
        _presensiList = presensi
            .where((raw) => !_isBarisAkhirPekanKosong(raw))
            .toList();

        if (_jadwalList.isNotEmpty) {
          final master = _jadwalList.first;
          _idJadwalMaster = master['id_Jadwal'] ?? 1;
          _jamMasukCtrl.text = (master['jam_Masuk'] ?? '08:30:00').toString();
          _jamPulangCtrl.text =
              (master['jam_Pulang'] ?? master['jam_Keluar'] ?? '17:00:00')
                  .toString();
          final rawKoord =
              (master['titik_koordinat'] ??
                      master['titik_Koordinat'] ??
                      kKoordinatDefaultKantor)
                  .toString();
          _koordinatTersimpan = rawKoord;
        }
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal memuat ulang data dashboard: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final listMenunggu = _izinList.where((iz) {
      if (iz is! Map) return false;
      final status = (iz['status_Approval'] ?? iz['status'] ?? 'Menunggu')
          .toString()
          .trim()
          .toLowerCase();
      return status == 'menunggu';
    }).toList();

    final int jumlahMenunggu = listMenunggu.length;

    int menungguIzin = 0;
    int menungguSakit = 0;
    int menungguTerlambat = 0;
    int menungguPulangCepat = 0;

    for (final iz in listMenunggu) {
      final jenis = (iz['jenis_Izin'] ?? '').toString().trim().toLowerCase();
      if (jenis == 'izin') {
        menungguIzin++;
      } else if (jenis == 'sakit') {
        menungguSakit++;
      } else if (jenis.contains('terlambat')) {
        menungguTerlambat++;
      } else if (jenis.contains('pulang') || jenis.contains('cepat')) {
        menungguPulangCepat++;
      } else {
        menungguIzin++;
      }
    }

    final Map<String, int> rincianMenunggu = {
      if (menungguIzin > 0) 'Izin': menungguIzin,
      if (menungguSakit > 0) 'Sakit': menungguSakit,
      if (menungguTerlambat > 0) 'Terlambat': menungguTerlambat,
      if (menungguPulangCepat > 0) 'Pulang Cepat': menungguPulangCepat,
    };

    final tabs = [
      LaporanRealtimeTab(
        adminData: widget.adminData,
        karyawanList: _karyawanList,
        presensiList: _presensiList,
        izinList: _izinList,
        waktuRealTime: _waktuRealTime,
        sopMasuk: _jamMasukCtrl.text.trim().isNotEmpty
            ? (_jamMasukCtrl.text.trim().length >= 5
                  ? _jamMasukCtrl.text.trim().substring(0, 5)
                  : _jamMasukCtrl.text.trim())
            : '08:30',
        sopPulang: _jamPulangCtrl.text.trim().isNotEmpty
            ? (_jamPulangCtrl.text.trim().length >= 5
                  ? _jamPulangCtrl.text.trim().substring(0, 5)
                  : _jamPulangCtrl.text.trim())
            : '17:00',
        onRefresh: _refreshAll,
        onNavigateToApproval: () => setState(() {
          _selectedIndex = 3;
          _approvalFilterStatus = 'Menunggu';
        }),
        onBukaApproval: () => setState(() {
          _selectedIndex = 3;
          _approvalFilterStatus = 'Menunggu';
        }),
        jumlahMenunggu: jumlahMenunggu,
        rincianMenunggu: rincianMenunggu,
        onLogout: () => _showLogoutSheet(context),
      ),
      KelolaAkunTab(
        key: _kelolaAkunKey,
        adminData: widget.adminData,
        karyawanList: _karyawanList,
        waktuRealTime: _waktuRealTime,
        onRefresh: _refreshAll,
        onLogout: () => _showLogoutSheet(context),
      ),
      JadwalKantorTab(
        adminData: widget.adminData,
        waktuRealTime: _waktuRealTime,
        jamMasukCtrl: _jamMasukCtrl,
        jamPulangCtrl: _jamPulangCtrl,
        initialKoordinat: _koordinatTersimpan,
        idJadwalMaster: _idJadwalMaster,
        onRefresh: _refreshAll,
        onLogout: () => _showLogoutSheet(context),
        onJadwalSaved: _refreshAll,
      ),
      ApprovalIzinTab(
        izinList: _izinList,
        karyawanList: _karyawanList,
        initialStatus: _approvalFilterStatus,
        waktuRealTime: _waktuRealTime,
        idAdmin: widget.adminData['id_Admin'] ?? 1,
        idJadwalMaster: _idJadwalMaster,
        onRefresh: _refreshAll,
        onLogout: () => _showLogoutSheet(context),
      ),
      RekapEksporTab(
        karyawanList: _karyawanList,
        presensiList: _presensiList,
        waktuRealTime: _waktuRealTime,
        jamMasukCtrl: _jamMasukCtrl,
        jamPulangCtrl: _jamPulangCtrl,
        onRefresh: _refreshAll,
        onLogout: () => _showLogoutSheet(context),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth >= 800;

        return Scaffold(
          extendBody: true,
          backgroundColor: context.isDark
              ? const Color(0xFF0B1120)
              : const Color(0xFFF8FAFC),
          appBar: isDesktop
              ? AppBar(
                  title: Row(
                    children: [
                      const AppIcon(
                        'shieldCheck',
                        size: 24,
                        color: Color(0xFFE8630A),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          isDesktop
                              ? 'SISTEM MANAJEMEN PRESENSI PT VIFFX MALANG'
                              : 'Halo, ${widget.adminData['nama']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isDesktop ? 17 : 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  backgroundColor: const Color(0xFF001E6C),
                  foregroundColor: Colors.white,
                  actions: [
                    IconButton(
                      tooltip: 'Refresh Data',
                      icon: const AppIcon('refresh'),
                      onPressed: _refreshAll,
                    ),
                    const ThemeToggle(onColoredBar: true),
                    const SizedBox(width: 8),
                  ],
                )
              : null,
          body: isDesktop
              ? Row(
                  children: [
                    NavigationRail(
                      extended: constraints.maxWidth >= 1050,
                      backgroundColor: context.tint(Colors.indigo.shade50),
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (idx) => setState(() {
                        _selectedIndex = idx;
                        if (idx == 3) _approvalFilterStatus = null;
                      }),
                      selectedIconTheme: IconThemeData(
                        color: context.fg(Colors.indigo.shade900),
                      ),
                      selectedLabelTextStyle: TextStyle(
                        color: context.fg(Colors.indigo.shade900),
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                      unselectedLabelTextStyle: TextStyle(
                        color: context.fg(Colors.black54),
                        fontSize: 13,
                      ),
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16.0,
                          horizontal: 8.0,
                        ),
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: Colors.indigo.shade900,
                              child: const AppIcon(
                                'building-2',
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            if (constraints.maxWidth >= 1050) ...[
                              const SizedBox(height: 8),
                              Text(
                                'PANEL ADMIN HRD',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: context.fg(Colors.indigo.shade900),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      destinations: [
                        const NavigationRailDestination(
                          icon: AppIcon('chartSquare'),
                          selectedIcon: AppIcon('chartSquare'),
                          label: Text('Laporan Real-Time'),
                        ),
                        const NavigationRailDestination(
                          icon: AppIcon('usersGroupTwoRounded'),
                          selectedIcon: AppIcon('usersGroupTwoRounded'),
                          label: Text('Kelola Akun Karyawan'),
                        ),
                        const NavigationRailDestination(
                          icon: AppIcon('calendarMark'),
                          selectedIcon: AppIcon('calendarMark'),
                          label: Text('Master Jadwal Kantor'),
                        ),
                        NavigationRailDestination(
                          icon: _buildNavRailApprovalIcon(jumlahMenunggu),
                          selectedIcon: _buildNavRailApprovalIcon(
                            jumlahMenunggu,
                          ),
                          label: const Text('Approval Izin & Sakit'),
                        ),
                        const NavigationRailDestination(
                          icon: AppIcon('folderWithFiles'),
                          selectedIcon: AppIcon('folderWithFiles'),
                          label: Text('Rekap & Ekspor Data'),
                        ),
                      ],
                      trailing: Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: 20,
                              left: constraints.maxWidth >= 1050 ? 14 : 8,
                              right: constraints.maxWidth >= 1050 ? 14 : 8,
                            ),
                            child: Tooltip(
                              message: 'Logout',
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => _showLogoutSheet(context),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: constraints.maxWidth >= 1050
                                          ? 20
                                          : 12,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.isDark
                                          ? const Color(0xFF450A0A)
                                                .withValues(alpha: 0.7)
                                          : const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: context.isDark
                                            ? const Color(0xFF7F1D1D)
                                            : const Color(0xFFFECACA),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        AppIcon(
                                          'log-out',
                                          size: 18,
                                          color: context.isDark
                                              ? const Color(0xFFFCA5A5)
                                              : const Color(0xFFDC2626),
                                        ),
                                        if (constraints.maxWidth >= 1050) ...[
                                          const SizedBox(width: 10),
                                          Text(
                                            'Keluar / Logout',
                                            style: TextStyle(
                                              color: context.isDark
                                                  ? const Color(0xFFFCA5A5)
                                                  : const Color(0xFFDC2626),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const VerticalDivider(thickness: 1, width: 1),
                    Expanded(
                      child: Container(
                        color: context.tint(Colors.grey.shade100),
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: tabs[_selectedIndex],
                        ),
                      ),
                    ),
                  ],
                )
              : tabs[_selectedIndex],
          floatingActionButton: _selectedIndex == 1
              ? FloatingActionButton.extended(
                  onPressed: () =>
                      _kelolaAkunKey.currentState?.showFormDialog(),
                  backgroundColor: const Color(0xFFE8630A),
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                  icon: const AppIcon(
                    'user-plus',
                    color: Colors.white,
                    size: 16,
                  ),
                  label: const Text(
                    'Tambah Akun',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                )
              : null,
          bottomNavigationBar: isDesktop
              ? null
              : _buildAdminFloatingNavbar(jumlahMenunggu),
        );
      },
    );
  }

  Widget _buildNavRailApprovalIcon(int count) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const AppIcon('verifiedCheck'),
        if (count > 0)
          Positioned(
            top: -4,
            right: -8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8630A),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAdminFloatingNavbar(int pendingCount) {
    return SafeArea(
      top: false,
      bottom: true,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Container(
        height: 66,
        margin: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF001E6C),
          borderRadius: BorderRadius.circular(33),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF001E6C).withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Material(
          color: Colors.transparent,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildAdminNavItem(0, 'chartSquare', 'Laporan'),
              _buildAdminNavItem(1, 'usersGroupTwoRounded', 'Kelola Akun'),
              _buildAdminNavItem(2, 'calendarMark', 'Jadwal Kantor'),
              _buildAdminNavItem(
                3,
                'verifiedCheck',
                'Approval',
                badgeCount: pendingCount,
              ),
              _buildAdminNavItem(4, 'folderWithFiles', 'Rekap'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminNavItem(
    int index,
    String iconName,
    String label, {
    int badgeCount = 0,
  }) {
    final isActive = _selectedIndex == index;
    final color = isActive
        ? const Color(0xFFE8630A)
        : const Color(0xFFE8630A).withValues(alpha: 0.45);

    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _selectedIndex = index;
          if (index == 3) _approvalFilterStatus = null;
        }),
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AppIcon(iconName, size: 20, color: color),
                  if (badgeCount > 0)
                    Positioned(
                      top: -5,
                      right: -10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 15,
                          minHeight: 15,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8630A),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF001E6C),
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9.5,
                    letterSpacing: -0.2,
                    fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive
                      ? const Color(0xFFE8630A)
                      : Colors.transparent,
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: const Color(0xFFE8630A)
                                .withValues(alpha: 0.8),
                            blurRadius: 4,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
