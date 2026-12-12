import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/bukti_surat_viewer.dart';
import '../../../widgets/success_toast.dart';
import '../admin_helpers.dart';

class ApprovalIzinTab extends StatefulWidget {
  final List<dynamic> izinList;
  final List<dynamic> karyawanList;
  final String? initialStatus;
  final String waktuRealTime;
  final int idAdmin;
  final int? idJadwalMaster;
  final Future<void> Function() onRefresh;
  final VoidCallback onLogout;

  const ApprovalIzinTab({
    super.key,
    required this.izinList,
    this.karyawanList = const [],
    this.initialStatus,
    required this.waktuRealTime,
    required this.idAdmin,
    required this.idJadwalMaster,
    required this.onRefresh,
    required this.onLogout,
  });

  @override
  State<ApprovalIzinTab> createState() => _ApprovalIzinTabState();
}

class _ApprovalIzinTabState extends State<ApprovalIzinTab> {
  String? _izinTahun;
  int _izinBulan = 0;
  String _izinStatus = 'Semua';
  final TextEditingController _izinSearchCtrl = TextEditingController();
  final Set<String> _izinBulanDibuka =
      {};
  final Set<String> _izinBuktiDibuka =
      {};
  bool _izinInit = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialStatus != null && widget.initialStatus!.isNotEmpty) {
      _izinStatus = widget.initialStatus!;
    }
  }

  @override
  void didUpdateWidget(covariant ApprovalIzinTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatus != null &&
        widget.initialStatus != oldWidget.initialStatus &&
        widget.initialStatus!.isNotEmpty) {
      setState(() {
        _izinStatus = widget.initialStatus!;
      });
    }
  }

  @override
  void dispose() {
    _izinSearchCtrl.dispose();
    super.dispose();
  }

  List<dynamic> get _izinList => widget.izinList;
  List<dynamic> get _karyawanList => widget.karyawanList;
  String? _getFotoUrl(dynamic raw) => getFotoUrl(raw);
  Future<void> _refreshAll() => widget.onRefresh();
  Future<void> _showAutoCloseSuccessPopup(String pesan) =>
      showAutoCloseSuccessPopup(context, pesan);
  String _formatTanggal(dynamic raw) => formatTanggal(raw);
  String _inisialNama(String raw) => inisialNama(raw);
  void _showLogoutSheet(BuildContext context) => widget.onLogout();

  Map? _cariKaryawan(Map item) {
    final empId = item['id_Karyawan']?.toString();
    final empNama = (item['nama'] ?? '').toString().trim().toLowerCase();

    if (empId != null && empId.isNotEmpty) {
      for (final raw in _karyawanList) {
        if (raw is Map && raw['id_Karyawan']?.toString() == empId) {
          return raw;
        }
      }
    }
    if (empNama.isNotEmpty) {
      for (final raw in _karyawanList) {
        if (raw is Map &&
            (raw['nama'] ?? '').toString().trim().toLowerCase() == empNama) {
          return raw;
        }
      }
    }
    return null;
  }

  Future<void> _verifikasiIzin(dynamic idApproval, String status) async {
    if (idApproval == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'ID Approval belum tersedia, silakan tekan tombol Refresh di kanan atas.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final tanggal = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final res = await http.put(
      Uri.parse('${ApiService.baseUrl}/izin/verifikasi/$idApproval'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_Admin': widget.idAdmin,
        'status_Approval': status,
        'tanggal_Approval': tanggal,
        'id_Jadwal': widget.idJadwalMaster,
      }),
    );

    await _refreshAll();
    if (!mounted) return;
    final decoded = jsonDecode(res.body);
    final pesan = decoded['message'] ?? 'Pengajuan berhasil $status!';

    if (res.statusCode == 200) {
      _showAutoCloseSuccessPopup(pesan);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesan), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _showUbahKeputusanDialog(dynamic item) async {
    final idApproval = item['id_Approval'];
    final nama = item['nama'] ?? '-';
    final jenis = (item['jenis_Izin'] ?? 'Izin')
        .toString()
        .replaceAll('_', ' ')
        .toUpperCase();
    final statusSekarang = item['status_Approval'] ?? 'Menunggu';

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF001E6C).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: AppIcon('edit', size: 16, color: Color(0xFF001E6C)),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Ubah Keputusan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF001E6C),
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
              'Karyawan: $nama',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              'Jenis: $jenis',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            Text(
              'Alasan: ${item['alasan'] ?? '-'}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Status Saat Ini: $statusSekarang',
                style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(height: 24),
            const Text(
              'Pilih keputusan baru:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _verifikasiIzin(idApproval, 'Ditolak');
            },
            icon: const AppIcon.duotone(
              SolarIconsBoldDuotone.closeCircle,
              color: Colors.white,
              size: 16,
            ),
            label: const Text(
              'Tolak',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF047857),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _verifikasiIzin(idApproval, 'Disetujui');
            },
            icon: const AppIcon.duotone(
              SolarIconsBoldDuotone.checkCircle,
              color: Colors.white,
              size: 16,
            ),
            label: const Text(
              'Setujui',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  static const List<String> _namaBulanIzin = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String _labelBulanIzin(String key) {
    if (key.length != 7) return 'Tanpa Tanggal';
    final int m = int.tryParse(key.substring(5, 7)) ?? 0;
    if (m < 1 || m > 12) return 'Tanpa Tanggal';
    return '${_namaBulanIzin[m - 1]} ${key.substring(0, 4)}';
  }

  String _kunciBulanIzin(Map it) {
    final rawDate =
        it['tanggal_Pengajuan'] ?? it['tanggal'] ?? it['created_at'];
    final t = _formatTanggal(rawDate);
    if (RegExp(r'^\d{4}-\d{2}').hasMatch(t)) {
      return t.substring(0, 7);
    }
    return DateFormat('yyyy-MM').format(DateTime.now());
  }

  String _statusIzin(Map it) {
    final raw = (it['status_Approval'] ?? it['status'] ?? 'Menunggu')
        .toString()
        .trim();
    final lower = raw.toLowerCase();
    if (lower == 'menunggu') return 'Menunggu';
    if (lower == 'disetujui') return 'Disetujui';
    if (lower == 'ditolak') return 'Ditolak';
    return raw.isNotEmpty ? raw : 'Menunggu';
  }

  void _resetFilterIzin() {
    setState(() {
      _izinTahun = null;
      _izinBulan = 0;
      _izinStatus = 'Semua';
      _izinSearchCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Map> semua = _izinList.whereType<Map>().toList();

    final List<String> daftarTahun = {
      for (final it in semua)
        if (_kunciBulanIzin(it).isNotEmpty) _kunciBulanIzin(it).substring(0, 4),
    }.toList()..sort((a, b) => b.compareTo(a));

    final bool semuaTahun =
        _izinTahun == 'Semua' || (_izinTahun == null && daftarTahun.isEmpty);
    final String? tahunDipilih = semuaTahun
        ? null
        : (_izinTahun != null && daftarTahun.contains(_izinTahun)
              ? _izinTahun
              : (daftarTahun.isNotEmpty ? daftarTahun.first : null));

    if (!_izinInit) {
      _izinInit = true;
      final semuaKunci =
          semua.map(_kunciBulanIzin).where((k) => k.isNotEmpty).toList()
            ..sort((a, b) => b.compareTo(a));
      if (semuaKunci.isNotEmpty) _izinBulanDibuka.add(semuaKunci.first);
    }

    final String q = _izinSearchCtrl.text.trim().toLowerCase();

    bool lolosDasar(Map it) {
      final k = _kunciBulanIzin(it);
      if (tahunDipilih != null && !k.startsWith(tahunDipilih)) return false;
      if (_izinBulan != 0 &&
          (k.length != 7 || int.tryParse(k.substring(5, 7)) != _izinBulan)) {
        return false;
      }
      if (q.isNotEmpty) {
        final teks = '${it['nama']} ${it['jenis_Izin']} ${it['alasan']}'
            .toLowerCase();
        if (!teks.contains(q)) return false;
      }
      return true;
    }

    final List<Map> dasar = semua.where(lolosDasar).toList();
    int hitung(String st) => dasar.where((it) => _statusIzin(it) == st).length;
    final List<Map> hasil = _izinStatus == 'Semua'
        ? dasar
        : dasar.where((it) => _statusIzin(it) == _izinStatus).toList();

    final Map<String, List<Map>> grup = {};
    for (final it in hasil) {
      grup.putIfAbsent(_kunciBulanIzin(it), () => []).add(it);
    }
    final List<String> kunci = grup.keys.toList()
      ..sort((a, b) {
        if (a.isEmpty) return 1;
        if (b.isEmpty) return -1;
        return b.compareTo(a);
      });
    for (final list in grup.values) {
      list.sort((a, b) {
        final c = _formatTanggal(b['tanggal_Pengajuan'])
            .compareTo(_formatTanggal(a['tanggal_Pengajuan']));
        if (c != 0) return c;
        return (int.tryParse('${b['id_Approval']}') ?? 0).compareTo(
          int.tryParse('${a['id_Approval']}') ?? 0,
        );
      });
    }

    final bool adaFilter =
        _izinTahun != null ||
        _izinBulan != 0 ||
        _izinStatus != 'Semua' ||
        q.isNotEmpty;
    final bool paksaBuka =
        _izinBulan != 0 || q.isNotEmpty || _izinStatus == 'Menunggu';

    final int totalPending = hitung('Menunggu');
    final int totalDisetujui = hitung('Disetujui');
    final int totalDitolak = hitung('Ditolak');
    final int totalDasar = dasar.length;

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
                                  'Approval Izin',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Verifikasi izin, sakit & keterlambatan karyawan',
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
                                onTap: _refreshAll,
                                borderRadius: BorderRadius.circular(18),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF035397)
                                        .withValues(alpha: 0.65),
                                    shape: BoxShape.circle,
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
                                  onTap: () => _showLogoutSheet(context),
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF035397)
                                          .withValues(alpha: 0.65),
                                      shape: BoxShape.circle,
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
            offset: const Offset(0, -38),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            decoration: BoxDecoration(
              color: context.isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: context.isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF001E6C).withValues(alpha: 0.14),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$totalPending',
                            style: TextStyle(
                              fontSize: 38,
                              height: 1.0,
                              fontWeight: FontWeight.w800,
                              color: context.isDark
                                  ? Colors.white
                                  : const Color(0xFF001E6C),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'menunggu keputusan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: context.isDark
                                          ? Colors.white
                                          : const Color(0xFF001E6C),
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'dari $totalDasar pengajuan',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: totalPending > 0
                            ? const Color(0xFFFFF5EE)
                            : const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: totalPending > 0
                              ? const Color(0xFFE8630A).withValues(alpha: 0.4)
                              : const Color(0xFFA7F3D0),
                        ),
                      ),
                      child: Text(
                        totalPending > 0 ? 'Perlu tindakan' : 'Semua tuntas',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: totalPending > 0
                              ? const Color(0xFFB34A06)
                              : const Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    height: 10,
                    color: context.isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                    child: totalDasar == 0
                        ? const SizedBox(width: double.infinity)
                        : Row(
                            children: [
                              if (totalPending > 0)
                                Expanded(
                                  flex: totalPending,
                                  child: Container(
                                    color: const Color(0xFFE8630A),
                                  ),
                                ),
                              if (totalPending > 0 &&
                                  (totalDisetujui > 0 || totalDitolak > 0))
                                const SizedBox(width: 2),
                              if (totalDisetujui > 0)
                                Expanded(
                                  flex: totalDisetujui,
                                  child: Container(
                                    color: const Color(0xFF10B981),
                                  ),
                                ),
                              if (totalDisetujui > 0 && totalDitolak > 0)
                                const SizedBox(width: 2),
                              if (totalDitolak > 0)
                                Expanded(
                                  flex: totalDitolak,
                                  child: Container(
                                    color: const Color(0xFFEF4444),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      _buildLegendBullet(
                        'Menunggu',
                        totalPending,
                        const Color(0xFFE8630A),
                      ),
                      _buildLegendBullet(
                        'Disetujui',
                        totalDisetujui,
                        const Color(0xFF10B981),
                      ),
                      _buildLegendBullet(
                        'Ditolak',
                        totalDitolak,
                        const Color(0xFFEF4444),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            decoration: BoxDecoration(
              color: context.isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: context.isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 42,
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
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      const AppIcon(
                        'search',
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _izinSearchCtrl,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.isDark
                                ? Colors.white
                                : const Color(0xFF001E6C),
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: 'Cari nama, jenis, atau alasan...',
                            hintStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      if (_izinSearchCtrl.text.isNotEmpty)
                        InkWell(
                          onTap: () {
                            _izinSearchCtrl.clear();
                            setState(() {});
                          },
                          child: const AppIcon(
                            'close',
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            height: 42,
                            decoration: BoxDecoration(
                              color: context.isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF035397)
                                    .withValues(alpha: 0.60),
                                width: 1.5,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: tahunDipilih ?? 'Semua',
                                icon: AppIcon.duotone(
                                  SolarIconsBoldDuotone.altArrowDown,
                                  size: 18,
                                  color: context.isDark
                                      ? Colors.white
                                      : const Color(0xFFE8630A),
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: context.isDark
                                      ? Colors.white
                                      : const Color(0xFF001E6C),
                                ),
                                items: ['Semua', ...daftarTahun].map((t) {
                                  return DropdownMenuItem(
                                    value: t,
                                    child: Text(
                                      t == 'Semua' ? 'Semua Tahun' : t,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) =>
                                    setState(() => _izinTahun = val),
                              ),
                            ),
                          ),
                          Positioned(
                            top: -6,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              color: context.isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              child: const Text(
                                'Tahun',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF035397),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),

                    Expanded(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            height: 42,
                            decoration: BoxDecoration(
                              color: context.isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF035397)
                                    .withValues(alpha: 0.60),
                                width: 1.5,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                isExpanded: true,
                                value: _izinBulan,
                                icon: AppIcon.duotone(
                                  SolarIconsBoldDuotone.altArrowDown,
                                  size: 18,
                                  color: context.isDark
                                      ? Colors.white
                                      : const Color(0xFFE8630A),
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: context.isDark
                                      ? Colors.white
                                      : const Color(0xFF001E6C),
                                ),
                                items: [
                                  const DropdownMenuItem(
                                    value: 0,
                                    child: Text(
                                      'Semua Bulan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  for (int m = 1; m <= 12; m++)
                                    DropdownMenuItem(
                                      value: m,
                                      child: Text(
                                        _namaBulanIzin[m - 1],
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                ],
                                onChanged: (val) =>
                                    setState(() => _izinBulan = val ?? 0),
                              ),
                            ),
                          ),
                          Positioned(
                            top: -6,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              color: context.isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              child: const Text(
                                'Bulan',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF035397),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: ['Semua', 'Menunggu', 'Disetujui', 'Ditolak'].map((
                    f,
                  ) {
                    final bool on = _izinStatus == f;
                    final int count = f == 'Semua' ? dasar.length : hitung(f);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          onTap: () => setState(() => _izinStatus = f),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: on
                                  ? const Color(0xFF001E6C)
                                  : (context.isDark
                                        ? const Color(0xFF0F172A)
                                        : const Color(0xFFF8FAFC)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: on
                                    ? const Color(0xFF001E6C)
                                    : (context.isDark
                                          ? const Color(0xFF334155)
                                          : const Color(0xFFE2E8F0)),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$count',
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.0,
                                    fontWeight: FontWeight.w800,
                                    color: on
                                        ? Colors.white
                                        : (context.isDark
                                              ? Colors.white
                                              : const Color(0xFF001E6C)),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    f,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: on
                                          ? Colors.white
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          if (hasil.isEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              decoration: BoxDecoration(
                color: context.isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F6FC),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: AppIcon(
                          'inbox',
                          size: 24,
                          color: Color(0xFF035397),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tidak ada pengajuan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: context.isDark
                            ? Colors.white
                            : const Color(0xFF001E6C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Coba ubah kata kunci, status, atau periode.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    if (adaFilter) ...[
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _resetFilterIzin,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF001E6C),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Atur ulang filter',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            for (final k in kunci)
              _buildBulanIzin(
                k,
                grup[k]!,
                paksaBuka || _izinBulanDibuka.contains(k),
                paksaBuka,
              ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendBullet(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.isDark
                ? const Color(0xFF94A3B8)
                : const Color(0xFF475569),
          ),
        ),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: context.isDark ? Colors.white : const Color(0xFF001E6C),
          ),
        ),
      ],
    );
  }

  Widget _buildBulanIzin(
    String key,
    List<Map> items,
    bool terbuka,
    bool paksa,
  ) {
    final int menunggu = items
        .where((it) => _statusIzin(it) == 'Menunggu')
        .length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: context.isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.isDark
              ? const Color(0xFF334155)
              : const Color(0xFFE2E8F0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: paksa
                ? null
                : () => setState(() {
                    if (!_izinBulanDibuka.remove(key)) {
                      _izinBulanDibuka.add(key);
                    }
                  }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              color: context.isDark
                  ? const Color(0xFF0F172A)
                  : const Color(0xFFF8FAFC),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF001E6C).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: AppIcon(
                        'calendar-days',
                        size: 18,
                        color: Color(0xFF001E6C),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _labelBulanIzin(key),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.isDark
                                ? Colors.white
                                : const Color(0xFF001E6C),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${items.length} pengajuan',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (menunggu > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5EE),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFE8630A).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        '$menunggu menunggu',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB34A06),
                        ),
                      ),
                    ),
                  AnimatedRotation(
                    turns: terbuka ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: const AppIcon.duotone(
                      SolarIconsBoldDuotone.altArrowDown,
                      size: 20,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),

          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: terbuka
                ? Container(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: context.isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [for (final it in items) _buildKartuIzin(it)],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _buildKartuIzin(Map item) {
    final String status = _statusIzin(item);
    final String jenisRaw = (item['jenis_Izin'] ?? 'Izin').toString();
    final String jenisLabel = jenisRaw.replaceAll('_', ' ').toUpperCase();
    final bool pending = status == 'Menunggu';

    final String nama = (item['nama'] ?? '-').toString();
    final emp = _cariKaryawan(item);
    final String jk =
        (item['jenis_Kelamin'] ?? emp?['jenis_Kelamin'] ?? 'Pria').toString();
    final fotoRaw = item['foto_wajah'] ??
        item['foto_Wajah'] ??
        item['foto_profil'] ??
        item['foto_Profil'] ??
        item['data_wajah'] ??
        item['data_Wajah'] ??
        emp?['foto_wajah'] ??
        emp?['foto_Wajah'] ??
        emp?['foto_profil'] ??
        emp?['foto_Profil'] ??
        emp?['data_wajah'] ??
        emp?['data_Wajah'];
    final String? fotoUrl = _getFotoUrl(fotoRaw);

    final Color warnaStatus = status == 'Disetujui'
        ? const Color(0xFF047857)
        : (status == 'Ditolak'
              ? const Color(0xFFB91C1C)
              : const Color(0xFFB34A06));
    final Color bgStatus = status == 'Disetujui'
        ? const Color(0xFFECFDF5)
        : (status == 'Ditolak'
              ? const Color(0xFFFEF2F2)
              : const Color(0xFFFFF5EE));
    final Color borderStatus = status == 'Disetujui'
        ? const Color(0xFFA7F3D0)
        : (status == 'Ditolak'
              ? const Color(0xFFFECACA)
              : const Color(0xFFE8630A).withValues(alpha: 0.4));

    Color bgJenis = const Color(0xFF035397).withValues(alpha: 0.1);
    Color fgJenis = const Color(0xFF035397);
    String iconJenis = 'file-text';
    if (jenisLabel.contains('SAKIT')) {
      bgJenis = const Color(0xFFE8630A).withValues(alpha: 0.1);
      fgJenis = const Color(0xFFB34A06);
      iconJenis = 'alert-circle';
    } else if (jenisLabel.contains('TERLAMBAT')) {
      bgJenis = const Color(0xFFFCD900).withValues(alpha: 0.25);
      fgJenis = const Color(0xFF001E6C);
      iconJenis = 'clock';
    }

    final idApproval =
        item['id_Approval'] ?? item['id_approval'] ?? item['id_Pengajuan_Izin'];
    final idStr = '${idApproval ?? ''}';
    final bool proofOpen = _izinBuktiDibuka.contains(idStr);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.isDark
              ? const Color(0xFF334155)
              : const Color(0xFFE2E8F0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (pending)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 4,
                color: const Color(0xFFE8630A),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: jk == 'Wanita'
                      ? const Color(0xFF035397)
                      : const Color(0xFF001E6C),
                  border: Border.all(
                    color: const Color(0xFF001E6C).withValues(alpha: 0.15),
                    width: 1.5,
                  ),
                ),
                child: ClipOval(
                  child: (fotoUrl != null && fotoUrl.isNotEmpty)
                      ? Image.network(
                          fotoUrl,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              _inisialNama(nama),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            _inisialNama(nama),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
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
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: bgStatus,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: borderStatus),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: warnaStatus,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: bgJenis,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(iconJenis, size: 11, color: fgJenis),
                              const SizedBox(width: 4),
                              Text(
                                jenisLabel,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: fgJenis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppIcon(
                              'calendar-days',
                              size: 12,
                              color: Color(0xFF475569),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatTanggal(item['tanggal_Pengajuan']),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.isDark
                  ? const Color(0xFF1E293B)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: context.isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Alasan',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item['alasan'] ?? '-'}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.isDark
                        ? Colors.white
                        : const Color(0xFF001E6C),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),

          if (pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _verifikasiIzin(idApproval, 'Ditolak'),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          AppIcon.duotone(
                            SolarIconsBoldDuotone.closeCircle,
                            size: 16,
                            color: Color(0xFFB91C1C),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Tolak',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB91C1C),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => _verifikasiIzin(idApproval, 'Disetujui'),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF047857),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          AppIcon.duotone(
                            SolarIconsBoldDuotone.checkCircle,
                            size: 16,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Setujui',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () => _showUbahKeputusanDialog(item),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F6FC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      AppIcon('edit', size: 14, color: Color(0xFF035397)),
                      SizedBox(width: 6),
                      Text(
                        'Ubah keputusan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF035397),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          if (jenisLabel == 'IZIN' ||
              jenisLabel == 'SAKIT' ||
              _urlBuktiSurat(item) != null) ...[
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: context.isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
              padding: const EdgeInsets.only(top: 8),
              child: _buildBuktiSuratModern(item, proofOpen, () {
                setState(() {
                  if (!_izinBuktiDibuka.remove(idStr)) {
                    _izinBuktiDibuka.add(idStr);
                  }
                });
              }),
            ),
          ],
        ],
      ),
    ),
  ],
),
);
  }

  String? _urlBuktiSurat(Map item) => BuktiSuratViewer.urlBuktiSurat(item);

  Widget _buildBuktiSuratModern(Map item, bool isOpen, VoidCallback onToggle) {
    return BuktiSuratViewer.modern(
      item: item,
      isOpen: isOpen,
      onToggle: onToggle,
    );
  }

}
