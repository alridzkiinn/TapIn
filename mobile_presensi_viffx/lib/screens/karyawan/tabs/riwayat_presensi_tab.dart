import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../karyawan_helpers.dart';

class RiwayatPresensiTab extends StatefulWidget {
  final List<dynamic> riwayatList;
  final Future<void> Function() onRefreshData;
  final String initialFilterStatus;

  const RiwayatPresensiTab({
    super.key,
    required this.riwayatList,
    required this.onRefreshData,
    this.initialFilterStatus = 'Semua',
  });

  @override
  State<RiwayatPresensiTab> createState() => RiwayatPresensiTabState();
}

class RiwayatPresensiTabState extends State<RiwayatPresensiTab> {
  int _riwayatBulan = DateTime.now().month;
  String _riwayatTahun = DateTime.now().year.toString();
  late String _filterStatusRiwayat;

  @override
  void initState() {
    super.initState();
    _filterStatusRiwayat = widget.initialFilterStatus;
  }

  void setFilterStatus(String status) {
    if (mounted) {
      setState(() => _filterStatusRiwayat = status);
    }
  }

  bool _cocokKategori(Map<dynamic, dynamic> item, String kat) {
    if (kat == 'Semua') return true;
    final label = getStatusLabel(item).toLowerCase();
    final ket = (item['keterangan'] ?? '').toString().toLowerCase();
    switch (kat) {
      case 'Hadir':
        return label.contains('hadir') &&
            !label.contains('terlambat') &&
            !ket.contains('terlambat');
      case 'Terlambat':
        return label.contains('terlambat') || ket.contains('terlambat');
      case 'Pulang Cepat':
        return label.contains('pulang cepat') ||
            ket.contains('pulang_cepat') ||
            ket.contains('pulang awal') ||
            ket.contains('pulang cepat');
      case 'Lembur':
        return label.contains('lembur') || ket.contains('lembur');
      case 'Izin/Sakit':
        return label.contains('izin') || label.contains('sakit');
      case 'Alpha':
        return label == 'alpha';
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textTitle = isDark ? Colors.white : const Color(0xFF001E6C);

    final List<Map<dynamic, dynamic>> semuaRiwayat = widget.riwayatList
        .map((e) => Map<dynamic, dynamic>.from(e as Map))
        .toList();

    final Set<String> setTahun = {
      DateTime.now().year.toString(),
      for (final it in semuaRiwayat)
        if (kunciBulanDariTanggal(it['tanggal']).length == 7)
          kunciBulanDariTanggal(it['tanggal']).substring(0, 4),
    };
    final List<String> daftarTahun = setTahun.toList()..sort((a, b) => b.compareTo(a));
    final String tahunAktif = (_riwayatTahun == 'Semua' || daftarTahun.contains(_riwayatTahun))
        ? _riwayatTahun
        : daftarTahun.first;

    final List<Map<dynamic, dynamic>> riwayatPeriode = semuaRiwayat.where((it) {
      final k = kunciBulanDariTanggal(it['tanggal']);
      if (k.length != 7) return false;
      if (tahunAktif != 'Semua' && !k.startsWith(tahunAktif)) return false;
      if (_riwayatBulan != 0) {
        final int bln = int.tryParse(k.substring(5, 7)) ?? 0;
        if (bln != _riwayatBulan) return false;
      }
      return true;
    }).toList();

    int hitungKat(String kat) => riwayatPeriode.where((it) => _cocokKategori(it, kat)).length;

    final List<Map<dynamic, dynamic>> hasilRiwayat = riwayatPeriode
        .where((it) => _cocokKategori(it, _filterStatusRiwayat))
        .toList()
      ..sort((a, b) => formatTanggal(b['tanggal']).compareTo(formatTanggal(a['tanggal'])));

    const kategoriChip = ['Semua', 'Hadir', 'Terlambat', 'Pulang Cepat', 'Lembur', 'Izin/Sakit', 'Alpha'];

    return RefreshIndicator(
      onRefresh: widget.onRefreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildKaryawanTabHeader(
              bottomPadding: 42,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Riwayat Presensi',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCD900),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${riwayatPeriode.length} Hari',
                          style: const TextStyle(color: Color(0xFF001E6C), fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_riwayatBulan == 0 ? "Semua Bulan" : namaBulanIndo[_riwayatBulan - 1]} $tahunAktif • PT VIFFX Malang',
                    style: const TextStyle(color: Color(0xFFDBEAFE), fontSize: 11.5),
                  ),
                ],
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -22),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(14),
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
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<int>(
                              isExpanded: true,
                              key: ValueKey('riw_bln_$_riwayatBulan'),
                              initialValue: _riwayatBulan,
                              decoration: InputDecoration(
                                labelText: 'Bulan',
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              items: [
                                const DropdownMenuItem(value: 0, child: Text('Semua Bulan', style: TextStyle(fontSize: 12))),
                                for (int m = 1; m <= 12; m++)
                                  DropdownMenuItem(value: m, child: Text(namaBulanIndo[m - 1], style: const TextStyle(fontSize: 12))),
                              ],
                              onChanged: (v) => setState(() => _riwayatBulan = v ?? 0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              key: ValueKey('riw_thn_$tahunAktif'),
                              initialValue: tahunAktif,
                              decoration: InputDecoration(
                                labelText: 'Tahun',
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              items: ['Semua', ...daftarTahun].map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 12)))).toList(),
                              onChanged: (v) => setState(() => _riwayatTahun = v ?? DateTime.now().year.toString()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: kategoriChip.map((kat) {
                            final isSelected = _filterStatusRiwayat == kat;
                            final count = kat == 'Semua' ? riwayatPeriode.length : hitungKat(kat);
                            return GestureDetector(
                              onTap: () => setState(() => _filterStatusRiwayat = kat),
                              child: Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFF001E6C) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFF001E6C) : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Text(
                                  '$kat ($count)',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                    color: isSelected ? Colors.white : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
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
                child: hasilRiwayat.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Text(
                            'Tidak ada data presensi pada periode ini.',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: hasilRiwayat.length,
                        itemBuilder: (ctx, idx) {
                          final item = hasilRiwayat[idx];
                          final status = getStatusLabel(item);
                          final jamMasukStr = (item['jam_Masuk'] ?? '-').toString();
                          final jamKeluarStr = (item['jam_Keluar'] ?? '-').toString();

                          Color statusColor;
                          Color statusBg;
                          if (status.contains('Pulang Cepat')) {
                            statusColor = Colors.deepOrange.shade700;
                            statusBg = const Color(0xFFFFF7ED);
                          } else if (status.contains('Terlambat')) {
                            statusColor = const Color(0xFFD97706);
                            statusBg = const Color(0xFFFEF3C7);
                          } else if (status.contains('Hadir')) {
                            statusColor = const Color(0xFF16A34A);
                            statusBg = const Color(0xFFDCFCE7);
                          } else if (status.contains('Lembur')) {
                            statusColor = const Color(0xFF7C3AED);
                            statusBg = const Color(0xFFEDE9FE);
                          } else if (status.contains('Alpha')) {
                            statusColor = const Color(0xFFDC2626);
                            statusBg = const Color(0xFFFEE2E2);
                          } else {
                            statusColor = const Color(0xFF035397);
                            statusBg = const Color(0xFFE0F2FE);
                          }

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      formatTanggal(item['tanggal']),
                                      style: TextStyle(color: textTitle, fontSize: 13, fontWeight: FontWeight.w800),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: statusBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          AppIcon.duotone(
                                            SolarIconsBoldDuotone.login2,
                                            size: 16,
                                            color: context.fg(const Color(0xFF035397)),
                                          ),
                                          const SizedBox(width: 6),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text('Masuk', style: TextStyle(color: Color(0xFF64748B), fontSize: 9.5)),
                                              Text(
                                                jamMasukStr,
                                                style: TextStyle(color: textTitle, fontSize: 12, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Row(
                                        children: [
                                          const AppIcon.duotone(
                                            SolarIconsBoldDuotone.logout2,
                                            size: 16,
                                            color: Color(0xFFE8630A),
                                          ),
                                          const SizedBox(width: 6),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text('Pulang', style: TextStyle(color: Color(0xFF64748B), fontSize: 9.5)),
                                              Text(
                                                jamKeluarStr,
                                                style: TextStyle(color: textTitle, fontSize: 12, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if ((item['keterangan'] ?? '').toString().isNotEmpty && item['keterangan'] != '-') ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Catatan: ${item['keterangan']}',
                                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 10.5, fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
