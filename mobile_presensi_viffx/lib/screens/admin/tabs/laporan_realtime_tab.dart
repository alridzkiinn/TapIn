import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../admin_helpers.dart';

class LaporanRealtimeTab extends StatefulWidget {
  final Map<String, dynamic> adminData;
  final List<dynamic> karyawanList;
  final List<dynamic> presensiList;
  final List<dynamic> izinList;
  final String waktuRealTime;
  final String sopMasuk;
  final String sopPulang;
  final Future<void> Function() onRefresh;
  final VoidCallback? onNavigateToApproval;
  final VoidCallback? onBukaApproval;
  final int? jumlahMenunggu;
  final Map<String, int>? rincianMenunggu;
  final VoidCallback onLogout;

  const LaporanRealtimeTab({
    super.key,
    required this.adminData,
    required this.karyawanList,
    required this.presensiList,
    required this.izinList,
    required this.waktuRealTime,
    required this.sopMasuk,
    required this.sopPulang,
    required this.onRefresh,
    this.onNavigateToApproval,
    this.onBukaApproval,
    this.jumlahMenunggu,
    this.rincianMenunggu,
    required this.onLogout,
  });

  @override
  State<LaporanRealtimeTab> createState() => _LaporanRealtimeTabState();
}

class _LaporanRealtimeTabState extends State<LaporanRealtimeTab> {
  final TextEditingController _searchMonitoringCtrl = TextEditingController();
  String _filterMonitoring = 'Semua';
  bool _kpiSectionExpanded = true;

  @override
  void dispose() {
    _searchMonitoringCtrl.dispose();
    super.dispose();
  }

  List<dynamic> get _presensiHariIniList {
    final today = tanggalHariIni;
    return widget.presensiList.where((raw) {
      final p = raw as Map;
      if (formatTanggal(p['tanggal']) != today) return false;
      final jamMasuk = (p['jam_Masuk'] ?? '').toString().trim();
      final status = (p['status'] ?? '').toString().trim().toLowerCase();
      return jamMasuk.isNotEmpty || status == 'izin' || status == 'sakit';
    }).toList();
  }

  List<dynamic> get _terlambatHariIniList {
    return _presensiHariIniList.where((raw) {
      final p = raw as Map;
      final statusLabel = getStatusLabel(p).toLowerCase();
      final ket = (p['keterangan'] ?? '').toString().toLowerCase();
      return statusLabel.contains('terlambat') || ket.contains('terlambat');
    }).toList();
  }

  List<dynamic> get _pulangCepatHariIniList {
    return _presensiHariIniList.where((raw) {
      final p = raw as Map;
      final ket = (p['keterangan'] ?? '').toString().toLowerCase();
      final jamKeluar = (p['jam_Keluar'] ?? '').toString().trim();
      return jamKeluar.isNotEmpty &&
          (ket.contains('pulang_cepat') ||
              ket.contains('pulang awal') ||
              ket.contains('pulang cepat'));
    }).toList();
  }

  List<dynamic> get _izinSakitHariIniList {
    final today = tanggalHariIni;
    return widget.presensiList.where((raw) {
      final p = raw as Map;
      if (formatTanggal(p['tanggal']) != today) return false;
      final status = (p['status'] ?? '').toString().trim().toLowerCase();
      final ket = (p['keterangan'] ?? '').toString().trim().toLowerCase();
      return status == 'izin' ||
          status == 'sakit' ||
          ket.contains('izin') ||
          ket.contains('sakit');
    }).toList();
  }

  List<dynamic> get _lemburHariIniList {
    return _presensiHariIniList.where((raw) {
      final p = raw as Map;
      final ket = (p['keterangan'] ?? '').toString().toLowerCase();
      final jamKeluar = (p['jam_Keluar'] ?? '').toString().trim();
      return jamKeluar.isNotEmpty && ket.contains('lembur');
    }).toList();
  }

  List<dynamic> get _belumPresensiHariIniList {
    if (!apakahHariKerja) return [];

    final Set<int> idSudahPresensi = _presensiHariIniList.map((raw) {
      final p = raw as Map;
      return int.tryParse(p['id_Karyawan'].toString()) ?? -1;
    }).toSet();

    return widget.karyawanList.where((raw) {
      final k = raw as Map;
      final idK = int.tryParse(k['id_Karyawan'].toString()) ?? -2;
      return !idSudahPresensi.contains(idK);
    }).toList();
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  String _getLabelMonitoringFilter(String key) {
    if (key == 'Belum' || key == 'Belum Presensi') return 'Belum Presensi';
    if (key == 'PulangCepat' || key == 'Pulang Cepat') return 'Pulang Cepat';
    if (key == 'IzinSakit' || key == 'Izin/Sakit') return 'Izin / Sakit';
    return key;
  }

  Widget _buildMiniKpiBadge({
    required String label,
    required int count,
    required String iconName,
    required Color iconColor,
    required Color bgColor,
    required String filterKey,
    required bool isWeekend,
  }) {
    final bool isActive = !isWeekend &&
        (_filterMonitoring == filterKey ||
            (_filterMonitoring == 'Izin/Sakit' && filterKey == 'IzinSakit') ||
            (_filterMonitoring == 'IzinSakit' && filterKey == 'Izin/Sakit') ||
            (_filterMonitoring == 'Pulang Cepat' &&
                filterKey == 'PulangCepat') ||
            (_filterMonitoring == 'PulangCepat' &&
                filterKey == 'Pulang Cepat') ||
            (_filterMonitoring == 'Belum Presensi' && filterKey == 'Belum') ||
            (_filterMonitoring == 'Belum' && filterKey == 'Belum Presensi'));

    return InkWell(
      onTap: () {
        if (isWeekend) {
          showWeekendDialog(context);
          return;
        }
        setState(() {
          _filterMonitoring = isActive ? 'Semua' : filterKey;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? iconColor : bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? iconColor : iconColor.withValues(alpha: 0.3),
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              iconName,
              size: 13,
              color: isActive ? Colors.white : iconColor,
            ),
            const SizedBox(width: 4.5),
            Text(
              '$label: $count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: isActive ? Colors.white : iconColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCardItem({
    required String title,
    required String subtitle,
    required int count,
    required String iconName,
    required Color iconColor,
    required Color iconBg,
    required String filterKey,
    required bool isWeekend,
  }) {
    final bool isActive = !isWeekend &&
        (_filterMonitoring == filterKey ||
            (_filterMonitoring == 'Izin/Sakit' && filterKey == 'IzinSakit') ||
            (_filterMonitoring == 'IzinSakit' && filterKey == 'Izin/Sakit') ||
            (_filterMonitoring == 'Pulang Cepat' &&
                filterKey == 'PulangCepat') ||
            (_filterMonitoring == 'PulangCepat' &&
                filterKey == 'Pulang Cepat') ||
            (_filterMonitoring == 'Belum Presensi' && filterKey == 'Belum') ||
            (_filterMonitoring == 'Belum' && filterKey == 'Belum Presensi'));

    return InkWell(
      onTap: () {
        if (isWeekend) {
          showWeekendDialog(context);
          return;
        }
        setState(() {
          _filterMonitoring = isActive ? 'Semua' : filterKey;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFFF0F6FC)
              : (context.isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? const Color(0xFF001E6C)
                : (context.isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0)),
            width: isActive ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: AppIcon(iconName, size: 18, color: iconColor),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: iconColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.isDark
                    ? Colors.white
                    : const Color(0xFF001E6C),
              ),
            ),
            const SizedBox(height: 2),
            Flexible(
              child: Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _getFotoProfilUrl(Map emp, [Map? p]) {
    dynamic rawFoto = emp['foto_wajah'] ??
        emp['foto_Wajah'] ??
        emp['foto_Profil'] ??
        emp['foto_profil'] ??
        emp['foto'] ??
        emp['data_wajah'] ??
        emp['data_Wajah'] ??
        p?['foto_wajah'] ??
        p?['foto_Wajah'] ??
        p?['foto_Scan_Masuk'] ??
        p?['foto_scan_masuk'];

    if (rawFoto == null || rawFoto.toString().trim().isEmpty) {
      final empId = emp['id_Karyawan']?.toString();
      if (empId != null && empId.isNotEmpty) {
        for (var k in widget.karyawanList) {
          if (k is Map && k['id_Karyawan']?.toString() == empId) {
            rawFoto = k['foto_wajah'] ??
                k['foto_Wajah'] ??
                k['foto_Profil'] ??
                k['foto_profil'] ??
                k['foto'] ??
                k['data_wajah'] ??
                k['data_Wajah'];
            if (rawFoto != null && rawFoto.toString().trim().isNotEmpty) {
              break;
            }
          }
        }
      }
    }

    return getFotoUrl(rawFoto);
  }

  Widget _buildAvatar({
    required String nama,
    required double radius,
    String? fotoUrl,
    String? jenisKelamin,
    double fontSize = 13,
  }) {
    final jk = (jenisKelamin ?? '').toString().trim();
    final Color fallbackBg =
        jk.toLowerCase() == 'wanita' || jk.toLowerCase() == 'perempuan'
            ? const Color(0xFF035397)
            : const Color(0xFF001E6C);

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fallbackBg,
        border: Border.all(
          color: const Color(0xFF001E6C).withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: ClipOval(
        child: (fotoUrl != null && fotoUrl.isNotEmpty)
            ? Image.network(
                fotoUrl,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Text(
                    inisialNama(nama),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: fontSize,
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  inisialNama(nama),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: fontSize,
                  ),
                ),
              ),
      ),
    );
  }

  void _showEmployeeDetailSheet(Map<String, dynamic> item) {
    final emp = item['karyawan'] as Map;
    final p = item['presensi'] as Map?;
    final String status = item['status'] as String;
    final String masuk = item['masuk'] as String;
    final String pulang = item['pulang'] as String;
    final String keterangan = (p?['keterangan'] ?? '').toString().trim();

    final String jamMasukVal =
        (p?['jam_Masuk'] ?? p?['jam_masuk'] ?? masuk).toString().trim();
    final bool hasMasuk = status != 'Belum Presensi' &&
        jamMasukVal.isNotEmpty &&
        jamMasukVal != '-' &&
        jamMasukVal != '--:--' &&
        jamMasukVal.toLowerCase() != 'null';

    final String jamKeluarVal =
        (p?['jam_Keluar'] ?? p?['jam_keluar'] ?? pulang).toString().trim();
    final bool hasKeluar = status != 'Belum Presensi' &&
        jamKeluarVal.isNotEmpty &&
        jamKeluarVal != '-' &&
        jamKeluarVal != '--:--' &&
        jamKeluarVal.toLowerCase() != 'null';

    String getCleanStr(dynamic val) {
      if (val == null) return '';
      final s = val.toString().trim();
      if (s.isEmpty || s.toLowerCase() == 'null' || s == '-') return '';
      return s;
    }

    String lokasiMasuk = '-';
    if (hasMasuk) {
      final am = getCleanStr(
        p?['alamat_Masuk'] ?? p?['alamat_masuk'] ?? p?['alamat'],
      );
      if (am.isNotEmpty) {
        lokasiMasuk = am;
      } else {
        final gpsM = getCleanStr(
          p?['koordinat_Gps_Masuk'] ??
              p?['koordinat_gps_masuk'] ??
              p?['koordinat_Gps'] ??
              p?['koordinat_gps'],
        );
        if (gpsM.isNotEmpty) {
          lokasiMasuk = gpsM;
        } else {
          lokasiMasuk = 'Kantor PT VIFFX Malang';
        }
      }
    }

    String lokasiKeluar = '-';
    if (hasKeluar) {
      final ak = getCleanStr(
        p?['alamat_Keluar'] ?? p?['alamat_keluar'],
      );
      if (ak.isNotEmpty) {
        lokasiKeluar = ak;
      } else {
        final gpsK = getCleanStr(
          p?['koordinat_Gps_Keluar'] ??
              p?['koordinat_gps_keluar'],
        );
        if (gpsK.isNotEmpty) {
          lokasiKeluar = gpsK;
        } else {
          lokasiKeluar = 'Kantor PT VIFFX Malang';
        }
      }
    }

    Color badgeColor = const Color(0xFF047857);
    Color badgeBg = const Color(0xFFECFDF5);
    if (status == 'Terlambat') {
      badgeColor = const Color(0xFFB45309);
      badgeBg = const Color(0xFFFEF3C7);
    } else if (status == 'Pulang Cepat') {
      badgeColor = const Color(0xFFE8630A);
      badgeBg = const Color(0xFFFFF5EE);
    } else if (status == 'Belum Presensi') {
      badgeColor = const Color(0xFFE11D48);
      badgeBg = const Color(0xFFFFF1F2);
    } else if (status == 'Izin' ||
        status == 'Sakit' ||
        (item['isIzinSakit'] == true)) {
      badgeColor = Colors.blue.shade700;
      badgeBg = const Color(0xFFEFF6FF);
    } else if (item['isLembur'] == true || status.contains('Lembur')) {
      badgeColor = Colors.purple.shade700;
      badgeBg = const Color(0xFFF5F3FF);
    }

    final String? fotoMasukUrl = (hasMasuk && p != null)
        ? getFotoUrl(
            p['foto_Scan_Masuk'] ?? p['foto_scan_masuk'],
          )
        : null;
    final String? fotoPulangUrl = (hasKeluar && p != null)
        ? getFotoUrl(
            p['foto_Scan_Keluar'] ??
                p['foto_scan_keluar'] ??
                p['foto_Keluar'] ??
                p['foto_keluar'],
          )
        : null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.of(context).size.height * 0.88,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: context.isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAvatar(
                    nama: emp['nama'] ?? 'K',
                    radius: 24,
                    fotoUrl: _getFotoProfilUrl(emp, p),
                    jenisKelamin: emp['jenis_Kelamin'] ?? emp['jenis_kelamin'],
                    fontSize: 15,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          emp['nama'] ?? '-',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: context.isDark
                                ? Colors.white
                                : const Color(0xFF001E6C),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          emp['jabatan'] ?? 'Staff',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFE8630A),
                          ),
                        ),
                        Text(
                          'ID Karyawan: #${emp['id_Karyawan'] ?? '-'}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(ctx),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Center(
                        child: AppIcon(
                          'close',
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: context.isDark
                              ? const Color(0xFF0F172A)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Status: ',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    status,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: const [
                                AppIcon(
                                  'shield-check',
                                  size: 14,
                                  color: Color(0xFF035397),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Biometrik Aktif',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF035397),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: Container(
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
                                  const Text(
                                    'CHECK IN',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF64748B),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (masuk.isNotEmpty &&
                                            masuk != '-' &&
                                            masuk != '--:--')
                                        ? '$masuk WIB'
                                        : '-',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: (masuk.isNotEmpty &&
                                              masuk != '-' &&
                                              masuk != '--:--')
                                          ? const Color(0xFF001E6C)
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF5EE),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE8630A)
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'CHECK OUT',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF64748B),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (pulang.isNotEmpty &&
                                            pulang != '-' &&
                                            pulang != '--:--')
                                        ? '$pulang WIB'
                                        : '-',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: (pulang.isNotEmpty &&
                                              pulang != '-' &&
                                              pulang != '--:--')
                                          ? const Color(0xFFE8630A)
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.isDark
                              ? const Color(0xFF0F172A)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AppIcon(
                                  'map-pin',
                                  size: 14,
                                  color: lokasiMasuk == '-'
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF035397),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Lokasi Masuk',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: lokasiMasuk == '-'
                                        ? const Color(0xFF64748B)
                                        : const Color(0xFF001E6C),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              lokasiMasuk,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: lokasiMasuk == '-'
                                    ? const Color(0xFF64748B)
                                    : const Color(0xFF334155),
                                fontStyle: lokasiMasuk == '-'
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Divider(
                              height: 1,
                              color: Color(0xFFE2E8F0),
                            ),
                            const SizedBox(height: 8),

                            Row(
                              children: [
                                AppIcon(
                                  'map-pin',
                                  size: 14,
                                  color: lokasiKeluar == '-'
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFFE8630A),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Lokasi Keluar',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: lokasiKeluar == '-'
                                        ? const Color(0xFF64748B)
                                        : const Color(0xFF001E6C),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              lokasiKeluar,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: lokasiKeluar == '-'
                                    ? const Color(0xFF64748B)
                                    : const Color(0xFF334155),
                                fontStyle: lokasiKeluar == '-'
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Divider(
                              height: 1,
                              color: Color(0xFFE2E8F0),
                            ),
                            const SizedBox(height: 8),

                            Row(
                              children: [
                                AppIcon(
                                  'info-circle',
                                  size: 13,
                                  color: keterangan.isNotEmpty
                                      ? const Color(0xFF035397)
                                      : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Keterangan',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: keterangan.isNotEmpty
                                        ? const Color(0xFF001E6C)
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              keterangan.isNotEmpty ? keterangan : '-',
                              style: TextStyle(
                                fontSize: 11,
                                color: keterangan.isNotEmpty
                                    ? const Color(0xFF334155)
                                    : const Color(0xFF64748B),
                                fontStyle: keterangan.isEmpty
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (fotoMasukUrl != null || fotoPulangUrl != null) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (fotoMasukUrl != null)
                              Expanded(
                                child: _buildPhotoCard(
                                  context: context,
                                  title: 'Foto Masuk',
                                  imageUrl: fotoMasukUrl,
                                  titleColor: const Color(0xFF001E6C),
                                ),
                              ),
                            if (fotoMasukUrl != null && fotoPulangUrl != null)
                              const SizedBox(width: 12),
                            if (fotoPulangUrl != null)
                              Expanded(
                                child: _buildPhotoCard(
                                  context: context,
                                  title: 'Foto Pulang',
                                  imageUrl: fotoPulangUrl,
                                  titleColor: const Color(0xFFE65100),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF001E6C),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Tutup',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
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
  }

  Widget _buildPhotoCard({
    required BuildContext context,
    required String title,
    required String imageUrl,
    required Color titleColor,
  }) {
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon.duotone(
                  SolarIconsBoldDuotone.magnifierZoomIn,
                  size: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
                const SizedBox(width: 2),
                Text(
                  'Perbesar',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _showFotoPreviewDialog(context, imageUrl, title),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    alignment: Alignment.center,
                    loadingBuilder: (ctx, child, progress) {
                      if (progress == null) return child;
                      return Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            value: progress.expectedTotalBytes != null
                                ? progress.cumulativeBytesLoaded /
                                    progress.expectedTotalBytes!
                                : null,
                            color: const Color(0xFF001E6C),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (_, _, _) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon.duotone(
                            SolarIconsBoldDuotone.galleryRemove,
                            size: 26,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gagal memuat',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x99000000),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon.duotone(
                          SolarIconsBoldDuotone.magnifierZoomIn,
                          size: 11,
                          color: Colors.white,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Zoom',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showFotoPreviewDialog(
    BuildContext context,
    String imageUrl,
    String title,
  ) {
    showDialog(
      context: context,
      barrierColor: const Color(0xD9000000),
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 550),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xA6000000),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIcon.duotone(
                            SolarIconsBoldDuotone.gallery,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      icon: const AppIcon.duotone(
                        SolarIconsBoldDuotone.closeCircle,
                        color: Colors.white,
                        size: 22,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xA6000000),
                        side: const BorderSide(color: Colors.white24),
                      ),
                      tooltip: 'Tutup Preview',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: InteractiveViewer(
                        panEnabled: true,
                        minScale: 0.8,
                        maxScale: 4.0,
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.contain,
                          loadingBuilder: (ctx, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              height: 320,
                              alignment: Alignment.center,
                              child: CircularProgressIndicator(
                                value: progress.expectedTotalBytes != null
                                    ? progress.cumulativeBytesLoaded /
                                        progress.expectedTotalBytes!
                                    : null,
                                color: Colors.white,
                              ),
                            );
                          },
                          errorBuilder: (_, _, _) => Container(
                            height: 220,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.all(20),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon.duotone(
                                  SolarIconsBoldDuotone.galleryRemove,
                                  color: Colors.white54,
                                  size: 40,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Gagal memuat foto presensi',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xA6000000),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon.duotone(
                        SolarIconsBoldDuotone.magnifierZoomIn,
                        size: 14,
                        color: Colors.white70,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Cubit / Zoom untuk memperbesar foto secara detail',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalKaryawan = widget.karyawanList.length;
    final listHariIni = _presensiHariIniList;
    final listTerlambat = _terlambatHariIniList;
    final listPulangCepat = _pulangCepatHariIniList;
    final listIzinSakit = _izinSakitHariIniList;
    final listLembur = _lemburHariIniList;
    final listBelum = _belumPresensiHariIniList;

    final hadirCount = listHariIni.length;
    final terlambatCount = listTerlambat.length;
    final pulangCepatCount = listPulangCepat.length;
    final izinSakitCount = listIzinSakit.length;
    final lemburCount = listLembur.length;
    final belumCount = apakahHariKerja ? listBelum.length : 0;
    final tepatWaktuCount = (hadirCount - terlambatCount).clamp(
      0,
      totalKaryawan,
    );

    final pendingIzinCount = widget.izinList.where((iz) {
      if (iz is! Map) return false;
      final status = (iz['status_Approval'] ?? iz['status'] ?? 'Menunggu')
          .toString()
          .trim()
          .toLowerCase();
      return status == 'menunggu';
    }).length;

    final totalMenunggu = widget.jumlahMenunggu ?? pendingIzinCount;

    String subteksRincian;
    final rincian = widget.rincianMenunggu;
    if (rincian != null && rincian.isNotEmpty) {
      final parts = <String>[];
      rincian.forEach((jenis, count) {
        if (count > 0) parts.add('$count $jenis');
      });
      if (parts.isNotEmpty) {
        subteksRincian = '${parts.join(', ')} perlu segera diverifikasi';
      } else {
        subteksRincian =
            'Izin/Sakit, Terlambat, atau Pulang Cepat perlu segera diverifikasi';
      }
    } else {
      subteksRincian =
          'Izin/Sakit, Terlambat, atau Pulang Cepat perlu segera diverifikasi';
    }

    final sopMasuk = widget.sopMasuk;
    final sopPulang = widget.sopPulang;

    final now = DateTime.now();
    final hariIniStr = widget.waktuRealTime.contains('•')
        ? widget.waktuRealTime.split('•').first.trim()
        : '${kNamaHari[now.weekday - 1]}, ${now.day.toString().padLeft(2, '0')} ${kNamaBulan[now.month - 1]} ${now.year}';
    final liveClockStr = widget.waktuRealTime.contains('•')
        ? widget.waktuRealTime.split('•').last.trim()
        : DateFormat('HH:mm:ss').format(now);

    String extractLokasiPresensi(Map presensiData) {
      final am = (presensiData['alamat_Masuk'] ??
              presensiData['alamat_masuk'] ??
              presensiData['alamat'])
          ?.toString()
          .trim();
      if (am != null && am.isNotEmpty) return am;

      final gpsMasuk = (presensiData['koordinat_Gps_Masuk'] ??
              presensiData['koordinat_gps_masuk'] ??
              presensiData['koordinat_Gps'] ??
              presensiData['koordinat_gps'])
          ?.toString()
          .trim();
      if (gpsMasuk != null && gpsMasuk.isNotEmpty) return gpsMasuk;

      final ak = (presensiData['alamat_Keluar'] ??
              presensiData['alamat_keluar'])
          ?.toString()
          .trim();
      if (ak != null && ak.isNotEmpty) return ak;

      final gpsKeluar = (presensiData['koordinat_Gps_Keluar'] ??
              presensiData['koordinat_gps_keluar'])
          ?.toString()
          .trim();
      if (gpsKeluar != null && gpsKeluar.isNotEmpty) return gpsKeluar;

      final lm = (presensiData['lokasi_Masuk'] ??
              presensiData['lokasi_masuk'])
          ?.toString()
          .trim();
      if (lm != null &&
          lm.isNotEmpty &&
          !lm.toLowerCase().contains('terlambat') &&
          !lm.toLowerCase().contains('pulang_cepat') &&
          !lm.toLowerCase().contains('izin') &&
          !lm.toLowerCase().contains('sakit')) {
        return lm;
      }

      return 'Kantor PT VIFFX Malang';
    }

    final List<Map<String, dynamic>> allMonitoringItems = widget.karyawanList
        .map<Map<String, dynamic>>((rawEmp) {
          final emp = Map<String, dynamic>.from(rawEmp as Map);
          final empId = emp['id_Karyawan']?.toString();

          final matchingPresensi = widget.presensiList.where((rawP) {
            if (rawP == null || rawP is! Map) return false;
            if (rawP['id_Karyawan']?.toString() != empId) return false;
            return formatTanggal(rawP['tanggal']) == tanggalHariIni;
          }).toList();

          Map? pMatch;
          if (matchingPresensi.isNotEmpty) {
            pMatch = matchingPresensi.firstWhere(
              (rawP) {
                final p = rawP as Map;
                final jm = (p['jam_Masuk'] ?? '').toString().trim();
                final st = (p['status'] ?? '').toString().trim();
                return jm.isNotEmpty || st.isNotEmpty;
              },
              orElse: () => matchingPresensi.first as Map,
            );
          }

          if (pMatch != null) {
            final p = Map<String, dynamic>.from(pMatch);
            final statusLabel = getStatusLabel(p);
            final stLower = (p['status'] ?? '').toString().trim().toLowerCase();
            final ketLower = (p['keterangan'] ?? '').toString().trim().toLowerCase();

            final String jamMasukRaw = (p['jam_Masuk'] ?? '').toString().trim();
            final String jamKeluarRaw = (p['jam_Keluar'] ?? '').toString().trim();
            final bool hasCheckIn = jamMasukRaw.isNotEmpty;

            final isIzinSakit = stLower == 'izin' ||
                stLower == 'sakit' ||
                ketLower.contains('izin') ||
                ketLower.contains('sakit');
            final isAlpha = stLower == 'alpha' ||
                statusLabel.toLowerCase() == 'alpha' ||
                ketLower.contains('alpha');

            final isTerlambat = hasCheckIn &&
                (statusLabel.toLowerCase().contains('terlambat') ||
                    ketLower.contains('terlambat'));
            final isPulangCepat = hasCheckIn &&
                ((jamKeluarRaw.isNotEmpty &&
                        (ketLower.contains('pulang_cepat') ||
                            ketLower.contains('pulang awal') ||
                            ketLower.contains('pulang cepat'))) ||
                    statusLabel.toLowerCase().contains('pulang cepat'));
            final isLembur = hasCheckIn &&
                jamKeluarRaw.isNotEmpty &&
                ketLower.contains('lembur');

            String finalStatus;
            String locStr;

            if (isIzinSakit) {
              finalStatus = (stLower == 'sakit' || ketLower.contains('sakit'))
                  ? 'Sakit'
                  : 'Izin';
              locStr = (p['keterangan'] != null &&
                      p['keterangan'].toString().trim().isNotEmpty)
                  ? p['keterangan'].toString()
                  : (finalStatus == 'Sakit'
                      ? 'Sakit (Tidak Masuk)'
                      : 'Izin (Tidak Masuk)');
            } else if (isAlpha) {
              finalStatus = 'Alpha';
              locStr = 'Alpha (Tanpa Keterangan)';
            } else if (!hasCheckIn) {
              finalStatus = 'Belum Presensi';
              locStr = apakahHariKerja
                  ? 'Belum melakukan absensi'
                  : 'Akhir pekan (Non-operasional)';
            } else if (isTerlambat) {
              finalStatus = 'Terlambat';
              locStr = extractLokasiPresensi(p);
            } else if (isPulangCepat) {
              finalStatus = 'Pulang Cepat';
              locStr = extractLokasiPresensi(p);
            } else {
              finalStatus = 'Tepat Waktu';
              locStr = extractLokasiPresensi(p);
            }

            final String masukStr = hasCheckIn ? jamMasukRaw : '-';
            final String pulangStr = jamKeluarRaw.isNotEmpty ? jamKeluarRaw : '-';

            return {
              'karyawan': emp,
              'presensi': p,
              'checkedIn': hasCheckIn && !isIzinSakit && !isAlpha,
              'isIzinSakit': isIzinSakit,
              'isLembur': isLembur,
              'isTerlambat': isTerlambat,
              'isPulangCepat': isPulangCepat,
              'status': finalStatus,
              'statusLabel': !hasCheckIn && !isIzinSakit && !isAlpha
                  ? 'Belum Presensi'
                  : statusLabel,
              'masuk': masukStr,
              'pulang': pulangStr,
              'location': locStr,
            };
          } else {
            return {
              'karyawan': emp,
              'presensi': null,
              'checkedIn': false,
              'isIzinSakit': false,
              'isLembur': false,
              'isTerlambat': false,
              'isPulangCepat': false,
              'status': 'Belum Presensi',
              'statusLabel': 'Belum Presensi',
              'masuk': '-',
              'pulang': '-',
              'location': apakahHariKerja
                  ? 'Belum melakukan absensi'
                  : 'Akhir pekan (Non-operasional)',
            };
          }
        })
        .toList();

    final query = _searchMonitoringCtrl.text.trim().toLowerCase();
    final filteredMonitoringItems = allMonitoringItems.where((item) {
      final emp = item['karyawan'] as Map;
      final checkedIn = item['checkedIn'] as bool;
      final bool isIzinSakit = item['isIzinSakit'] as bool? ?? false;
      final bool isLembur = item['isLembur'] as bool? ?? false;
      final bool isTerlambat = item['isTerlambat'] as bool? ?? false;
      final bool isPulangCepat = item['isPulangCepat'] as bool? ?? false;

      bool matchCat = true;
      if (_filterMonitoring == 'Hadir') {
        matchCat = checkedIn;
      } else if (_filterMonitoring == 'Belum Presensi' ||
          _filterMonitoring == 'Belum') {
        matchCat = !checkedIn && !isIzinSakit;
      } else if (_filterMonitoring == 'Terlambat') {
        matchCat = isTerlambat;
      } else if (_filterMonitoring == 'Pulang Cepat' ||
          _filterMonitoring == 'PulangCepat') {
        matchCat = isPulangCepat;
      } else if (_filterMonitoring == 'Izin/Sakit' ||
          _filterMonitoring == 'IzinSakit') {
        matchCat = isIzinSakit;
      } else if (_filterMonitoring == 'Lembur') {
        matchCat = isLembur;
      }

      if (!matchCat) return false;

      if (query.isNotEmpty) {
        final nama = (emp['nama'] ?? '').toString().toLowerCase();
        final idK = (emp['id_Karyawan'] ?? '').toString().toLowerCase();
        final jab = (emp['jabatan'] ?? '').toString().toLowerCase();
        return nama.contains(query) ||
            idK.contains(query) ||
            jab.contains(query);
      }

      return true;
    }).toList();

    final chips = [
      {'key': 'Semua', 'label': 'Semua', 'count': allMonitoringItems.length},
      {'key': 'Hadir', 'label': 'Hadir', 'count': hadirCount},
      {'key': 'Terlambat', 'label': 'Terlambat', 'count': terlambatCount},
      {
        'key': 'Pulang Cepat',
        'label': 'Pulang Cepat',
        'count': pulangCepatCount,
      },
      {
        'key': 'Izin/Sakit',
        'label': 'Izin/Sakit',
        'count': izinSakitCount,
      },
      {
        'key': 'Lembur',
        'label': 'Lembur',
        'count': lemburCount,
      },
      {'key': 'Belum Presensi', 'label': 'Belum Presensi', 'count': belumCount},
    ];

    final hasActiveFilter = _filterMonitoring != 'Semua' || query.isNotEmpty;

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
                Positioned(
                  left: -35,
                  bottom: 8,
                  child: Container(
                    width: 95,
                    height: 95,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF035397).withValues(alpha: 0.2),
                    ),
                  ),
                ),

                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 58),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: AppIcon(
                                'shieldCheck',
                                size: 24,
                                color: Color(0xFFE8630A),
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
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Halo, ',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'Admin HRD',
                                        style: TextStyle(
                                          color: Color(0xFFE8630A),
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Cabang Malang • Super Admin',
                                  style: TextStyle(
                                    color: Color(0xFFBFDBFE),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () async {
                              await widget.onRefresh();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Data berhasil disinkronkan!',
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
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                              ),
                              child: const Center(
                                child: AppIcon(
                                  'refresh',
                                  size: 18,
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
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                ),
                                child: const Center(
                                  child: AppIcon(
                                    'logout2',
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
                ),
              ),
              ],
            ),
          ),

          Transform.translate(
            offset: const Offset(0, -42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: context.isDark
                      ? const Color(0xFF1E293B)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF001E6C).withValues(alpha: 0.12),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hariIniStr,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Flexible(
                                    child: Text(
                                      liveClockStr,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: context.isDark
                                            ? Colors.white
                                            : const Color(0xFF001E6C),
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'WIB',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: apakahHariKerja
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: apakahHariKerja
                                  ? const Color(0xFFA7F3D0)
                                  : const Color(0xFFFECDD3),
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
                                  color: apakahHariKerja
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFE11D48),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                apakahHariKerja
                                    ? 'Hari Kerja'
                                    : 'Libur Akhir Pekan',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: apakahHariKerja
                                      ? const Color(0xFF047857)
                                      : const Color(0xFFE11D48),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFCD900)
                                  .withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFCD900)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppIcon(
                                  'clockCircle',
                                  size: 13,
                                  color: Color(0xFF001E6C),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'SOP: $sopMasuk - $sopPulang WIB',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF001E6C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F6FC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF035397)
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppIcon(
                                  'usersGroupRounded',
                                  size: 13,
                                  color: Color(0xFF035397),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$totalKaryawan Karyawan',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF035397),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Kehadiran Hari Ini',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: context.isDark
                                  ? Colors.white
                                  : const Color(0xFF001E6C),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          apakahHariKerja
                              ? '$hadirCount/$totalKaryawan Hadir • ${totalKaryawan > 0 ? (hadirCount * 100 / totalKaryawan).round() : 0}%'
                              : '0/$totalKaryawan • Non-Operasional',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: apakahHariKerja
                                ? const Color(0xFF035397)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Container(
                      height: 10,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: !apakahHariKerja || totalKaryawan == 0
                          ? const SizedBox.shrink()
                          : Row(
                              children: [
                                if (tepatWaktuCount > 0)
                                  Expanded(
                                    flex: tepatWaktuCount,
                                    child: Container(
                                      color: const Color(0xFF035397),
                                    ),
                                  ),
                                if (terlambatCount > 0)
                                  Expanded(
                                    flex: terlambatCount,
                                    child: Container(
                                      color: const Color(0xFFFCD900),
                                    ),
                                  ),
                                if (totalKaryawan - hadirCount > 0)
                                  Expanded(
                                    flex: totalKaryawan - hadirCount,
                                    child: Container(
                                      color: const Color(0xFFCBD5E1),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    if (apakahHariKerja) ...[
                      const SizedBox(height: 7),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            _buildLegendItem(
                              const Color(0xFF035397),
                              'Tepat Waktu ($tepatWaktuCount)',
                            ),
                            _buildLegendItem(
                              const Color(0xFFFCD900),
                              'Terlambat ($terlambatCount)',
                            ),
                            _buildLegendItem(
                              const Color(0xFFCBD5E1),
                              'Belum Presensi ($belumCount)',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          if (totalMenunggu > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: InkWell(
                onTap: widget.onBukaApproval ?? widget.onNavigateToApproval,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? const Color(0xFF2A1F17)
                        : const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFE8630A).withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE8630A).withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8630A),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFFE8630A,
                              ).withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: AppIcon.duotone(
                            SolarIconsBoldDuotone.bellBing,
                            size: 20,
                            color: Colors.white,
                            secondaryColor: Color(0xFFFCD900),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$totalMenunggu Pengajuan Menunggu Approval',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: context.isDark
                                    ? const Color(0xFFFFB074)
                                    : const Color(0xFF001E6C),
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subteksRincian,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: context.isDark
                                    ? Colors.grey.shade400
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      const AppIcon.duotone(
                        SolarIconsBoldDuotone.altArrowRight,
                        size: 20,
                        color: Color(0xFFE8630A),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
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
                          Text(
                            'Ringkasan Hari Ini',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: context.isDark
                                  ? Colors.white
                                  : const Color(0xFF001E6C),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Ketuk kartu untuk menyaring daftar monitoring',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => setState(
                        () => _kpiSectionExpanded = !_kpiSectionExpanded,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _kpiSectionExpanded ? 'Tutup' : 'Buka',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF035397),
                              ),
                            ),
                            const SizedBox(width: 3),
                            AppIcon(
                              _kpiSectionExpanded
                                  ? 'chevron-up'
                                  : 'chevron-down',
                              size: 13,
                              color: const Color(0xFF035397),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_kpiSectionExpanded) ...[
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final double screenWidth = MediaQuery.sizeOf(context).width;
                      final bool isNarrow = screenWidth < 390;
                      final bool isWide = constraints.maxWidth >= 700;
                      final int crossAxisCount = isWide ? 3 : 2;
                      final double cardWidth =
                          (constraints.maxWidth - (crossAxisCount - 1) * 10) /
                              crossAxisCount;
                      final double aspectRatio = isNarrow
                          ? 1.05
                          : (isWide ? (cardWidth / 140) : 1.25);

                      final kpiCards = [
                        _buildKpiCardItem(
                          title: 'Presensi Hari Ini',
                          subtitle: 'Sudah scan masuk',
                          count: apakahHariKerja ? hadirCount : 0,
                          iconName: 'userCheck',
                          iconColor: const Color(0xFF047857),
                          iconBg: const Color(0xFFECFDF5),
                          filterKey: 'Hadir',
                          isWeekend: !apakahHariKerja,
                        ),
                        _buildKpiCardItem(
                          title: 'Belum Presensi',
                          subtitle: 'Belum check-in',
                          count: apakahHariKerja ? belumCount : 0,
                          iconName: 'userCross',
                          iconColor: const Color(0xFFE11D48),
                          iconBg: const Color(0xFFFFF1F2),
                          filterKey: 'Belum',
                          isWeekend: !apakahHariKerja,
                        ),
                        _buildKpiCardItem(
                          title: 'Terlambat',
                          subtitle: 'Lewat jam masuk SOP',
                          count: apakahHariKerja ? terlambatCount : 0,
                          iconName: 'alarm',
                          iconColor: const Color(0xFFB45309),
                          iconBg: const Color(0xFFFEF3C7),
                          filterKey: 'Terlambat',
                          isWeekend: !apakahHariKerja,
                        ),
                        _buildKpiCardItem(
                          title: 'Pulang Cepat',
                          subtitle: 'Sebelum jam pulang SOP',
                          count: apakahHariKerja ? pulangCepatCount : 0,
                          iconName: 'exit',
                          iconColor: const Color(0xFFE8630A),
                          iconBg: const Color(0xFFFFF5EE),
                          filterKey: 'PulangCepat',
                          isWeekend: !apakahHariKerja,
                        ),
                        _buildKpiCardItem(
                          title: 'Izin / Sakit',
                          subtitle: 'Tidak masuk dengan izin',
                          count: apakahHariKerja ? izinSakitCount : 0,
                          iconName: 'documentText',
                          iconColor: Colors.blue.shade700,
                          iconBg: const Color(0xFFEFF6FF),
                          filterKey: 'IzinSakit',
                          isWeekend: !apakahHariKerja,
                        ),
                        _buildKpiCardItem(
                          title: 'Lembur',
                          subtitle: 'Melewati ≥1 jam pulang',
                          count: apakahHariKerja ? lemburCount : 0,
                          iconName: 'moon',
                          iconColor: Colors.purple.shade700,
                          iconBg: const Color(0xFFF5F3FF),
                          filterKey: 'Lembur',
                          isWeekend: !apakahHariKerja,
                        ),
                      ];

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        itemCount: kpiCards.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: aspectRatio,
                        ),
                        itemBuilder: (context, index) => kpiCards[index],
                      );
                    },
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildMiniKpiBadge(
                          label: 'Hadir',
                          count: apakahHariKerja ? hadirCount : 0,
                          iconName: 'userCheck',
                          iconColor: const Color(0xFF047857),
                          bgColor: const Color(0xFFECFDF5),
                          filterKey: 'Hadir',
                          isWeekend: !apakahHariKerja,
                        ),
                        const SizedBox(width: 6),
                        _buildMiniKpiBadge(
                          label: 'Belum',
                          count: apakahHariKerja ? belumCount : 0,
                          iconName: 'userCross',
                          iconColor: const Color(0xFFE11D48),
                          bgColor: const Color(0xFFFFF1F2),
                          filterKey: 'Belum',
                          isWeekend: !apakahHariKerja,
                        ),
                        const SizedBox(width: 6),
                        _buildMiniKpiBadge(
                          label: 'Terlambat',
                          count: apakahHariKerja ? terlambatCount : 0,
                          iconName: 'alarm',
                          iconColor: const Color(0xFFB45309),
                          bgColor: const Color(0xFFFEF3C7),
                          filterKey: 'Terlambat',
                          isWeekend: !apakahHariKerja,
                        ),
                        const SizedBox(width: 6),
                        _buildMiniKpiBadge(
                          label: 'Pulang Cepat',
                          count: apakahHariKerja ? pulangCepatCount : 0,
                          iconName: 'exit',
                          iconColor: const Color(0xFFE8630A),
                          bgColor: const Color(0xFFFFF5EE),
                          filterKey: 'PulangCepat',
                          isWeekend: !apakahHariKerja,
                        ),
                        const SizedBox(width: 6),
                        _buildMiniKpiBadge(
                          label: 'Izin/Sakit',
                          count: apakahHariKerja ? izinSakitCount : 0,
                          iconName: 'documentText',
                          iconColor: Colors.blue.shade700,
                          bgColor: const Color(0xFFEFF6FF),
                          filterKey: 'IzinSakit',
                          isWeekend: !apakahHariKerja,
                        ),
                        const SizedBox(width: 6),
                        _buildMiniKpiBadge(
                          label: 'Lembur',
                          count: apakahHariKerja ? lemburCount : 0,
                          iconName: 'moon',
                          iconColor: Colors.purple.shade700,
                          bgColor: const Color(0xFFF5F3FF),
                          filterKey: 'Lembur',
                          isWeekend: !apakahHariKerja,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 90),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              _filterMonitoring == 'Semua'
                                  ? 'Monitoring Presensi Masuk & Pulang'
                                  : 'Monitoring: ${_getLabelMonitoringFilter(_filterMonitoring)}',
                              maxLines: 1,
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
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF001E6C)
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '(${filteredMonitoringItems.length})',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF001E6C),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasActiveFilter) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _filterMonitoring = 'Semua';
                            _searchMonitoringCtrl.clear();
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF035397)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              AppIcon(
                                'rotate-ccw',
                                size: 11,
                                color: Color(0xFF035397),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Reset',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF035397),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? const Color(0xFF1E293B)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: context.isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchMonitoringCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau jabatan...',
                      hintStyle: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                      ),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(12.0),
                        child: AppIcon(
                          'search',
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      suffixIcon: _searchMonitoringCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const AppIcon(
                                'close',
                                size: 15,
                                color: Color(0xFF64748B),
                              ),
                              onPressed: () {
                                _searchMonitoringCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: chips.map((c) {
                      final key = c['key'] as String;
                      final bool isChipActive = _filterMonitoring == key ||
                          (_filterMonitoring == 'IzinSakit' &&
                              key == 'Izin/Sakit') ||
                          (_filterMonitoring == 'PulangCepat' &&
                              key == 'Pulang Cepat') ||
                          (_filterMonitoring == 'Belum' &&
                              key == 'Belum Presensi');
                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _filterMonitoring = c['key'] as String;
                            });
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isChipActive
                                  ? const Color(0xFF001E6C)
                                  : (context.isDark
                                      ? const Color(0xFF1E293B)
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isChipActive
                                    ? const Color(0xFF001E6C)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isChipActive) ...[
                                  const AppIcon(
                                    'check-circle',
                                    size: 12,
                                    color: Color(0xFFFCD900),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  "${c['label']} (${c['count']})",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isChipActive
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isChipActive
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),

                if (!apakahHariKerja && listHariIni.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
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
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFFF1F2),
                            border: Border.all(color: const Color(0xFFFECDD3)),
                          ),
                          child: const Center(
                            child: AppIcon('x-circle', size: 28),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Hari Libur Akhir Pekan',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF001E6C),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Hari ini adalah akhir pekan (Sabtu/Minggu). Tidak ada jadwal operasional presensi kantor.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (filteredMonitoringItems.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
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
                    ),
                    child: Column(
                      children: const [
                        AppIcon('search', size: 28, color: Color(0xFF94A3B8)),
                        SizedBox(height: 10),
                        Text(
                          'Karyawan Tidak Ditemukan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF001E6C),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Tidak ada data yang cocok dengan filter atau kata kunci saat ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredMonitoringItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final item = filteredMonitoringItems[idx];
                      final emp = item['karyawan'] as Map;
                      final String status = item['status'] as String;
                      final bool checkedIn = item['checkedIn'] as bool;
                      final String masuk = item['masuk'] as String;
                      final String pulang = item['pulang'] as String;
                      final String location = item['location'] as String;

                      Color badgeColor = const Color(0xFF047857);
                      Color badgeBg = const Color(0xFFECFDF5);
                      Color badgeBorder = const Color(0xFFA7F3D0);
                      if (status == 'Terlambat') {
                        badgeColor = const Color(0xFFB45309);
                        badgeBg = const Color(0xFFFEF3C7);
                        badgeBorder = const Color(0xFFFDE68A);
                      } else if (status == 'Pulang Cepat') {
                        badgeColor = const Color(0xFFE8630A);
                        badgeBg = const Color(0xFFFFF5EE);
                        badgeBorder = const Color(0xFFE8630A)
                            .withValues(alpha: 0.3);
                      } else if (status == 'Belum Presensi') {
                        badgeColor = const Color(0xFFE11D48);
                        badgeBg = const Color(0xFFFFF1F2);
                        badgeBorder = const Color(0xFFFECDD3);
                      } else if (status == 'Izin' ||
                          status == 'Sakit' ||
                          (item['isIzinSakit'] == true)) {
                        badgeColor = Colors.blue.shade700;
                        badgeBg = const Color(0xFFEFF6FF);
                        badgeBorder = const Color(0xFFBFDBFE);
                      } else if (item['isLembur'] == true ||
                          status.contains('Lembur')) {
                        badgeColor = Colors.purple.shade700;
                        badgeBg = const Color(0xFFF5F3FF);
                        badgeBorder = const Color(0xFFDDD6FE);
                      }

                      String displayStatus = status;
                      if ((item['isLembur'] == true) &&
                          !status.contains('Lembur') &&
                          (_filterMonitoring == 'Lembur')) {
                        displayStatus = '$status • Lembur';
                      }

                      return InkWell(
                        onTap: () => _showEmployeeDetailSheet(item),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(13),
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
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildAvatar(
                                    nama: emp['nama'] ?? 'K',
                                    radius: 20,
                                    fotoUrl: _getFotoProfilUrl(
                                      emp,
                                      item['presensi'] as Map?,
                                    ),
                                    jenisKelamin: emp['jenis_Kelamin'] ??
                                        emp['jenis_kelamin'],
                                    fontSize: 12.5,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          emp['nama'] ?? '-',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: context.isDark
                                                ? Colors.white
                                                : const Color(0xFF001E6C),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'ID: #${emp['id_Karyawan'] ?? '-'} • ${emp['jabatan'] ?? 'FP'}',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: badgeBorder),
                                    ),
                                    child: Text(
                                      displayStatus,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: badgeColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'MASUK',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          Text(
                                            masuk,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: checkedIn
                                                  ? const Color(0xFF001E6C)
                                                  : const Color(0xFF94A3B8),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'PULANG',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          Text(
                                            pulang,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: (pulang != '--:--' && pulang != '-')
                                                  ? const Color(0xFFE8630A)
                                                  : const Color(0xFF94A3B8),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        AppIcon(
                                          (item['isIzinSakit'] == true)
                                              ? 'clipboard-pen'
                                              : 'map-pin',
                                          size: 12,
                                          color: (item['isIzinSakit'] == true)
                                              ? Colors.blue.shade700
                                              : (status == 'Belum Presensi'
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF035397)),
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            (item['isIzinSakit'] == true)
                                                ? 'Alasan: $location'
                                                : location,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight:
                                                  (item['isIzinSakit'] == true)
                                                      ? FontWeight.w600
                                                      : FontWeight.normal,
                                              fontStyle: status == 'Belum Presensi'
                                                  ? FontStyle.italic
                                                  : FontStyle.normal,
                                              color:
                                                  (item['isIzinSakit'] == true)
                                                      ? Colors.blue.shade800
                                                      : (status == 'Belum Presensi'
                                                          ? const Color(0xFF94A3B8)
                                                          : const Color(0xFF64748B)),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: const [
                                      Text(
                                        'Detail',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF035397),
                                        ),
                                      ),
                                      SizedBox(width: 2),
                                      AppIcon(
                                        'chevron-right',
                                        size: 12,
                                        color: Color(0xFF035397),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
