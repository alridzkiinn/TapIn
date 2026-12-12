import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:excel/excel.dart' as xl;
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' as pdfx;
import 'package:pdf/widgets.dart' as pw;
import 'package:file_saver/file_saver.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/success_toast.dart';
import '../admin_helpers.dart';

class RekapEksporTab extends StatefulWidget {
  final List<dynamic> karyawanList;
  final List<dynamic> presensiList;
  final String waktuRealTime;
  final TextEditingController jamMasukCtrl;
  final TextEditingController jamPulangCtrl;
  final Future<void> Function() onRefresh;
  final VoidCallback onLogout;

  const RekapEksporTab({
    super.key,
    required this.karyawanList,
    required this.presensiList,
    required this.waktuRealTime,
    required this.jamMasukCtrl,
    required this.jamPulangCtrl,
    required this.onRefresh,
    required this.onLogout,
  });

  @override
  State<RekapEksporTab> createState() => _RekapEksporTabState();
}

class _RekapEksporTabState extends State<RekapEksporTab> {
  bool _filterRekapTerbuka = false;
  final TextEditingController _searchRekapCtrl = TextEditingController();
  DateTimeRange? _rekapDateRange;
  int _rekapBulan = DateTime.now().month;
  int _rekapTahun = DateTime.now().year;
  String _filterRekapJabatan = 'Semua';
  String _filterRekapStatus = 'Semua';
  final Set<String> _rekapOpenCards =
      {};

  @override
  void dispose() {
    _searchRekapCtrl.dispose();
    super.dispose();
  }

  List<dynamic> get _karyawanList => widget.karyawanList;
  List<dynamic> get _presensiList => widget.presensiList;
  TextEditingController get _jamMasukCtrl => widget.jamMasukCtrl;
  TextEditingController get _jamPulangCtrl => widget.jamPulangCtrl;
  Future<void> _refreshAll() => widget.onRefresh();
  void _showLogoutSheet(BuildContext context) => widget.onLogout();
  Future<void> _showAutoCloseSuccessPopup(String pesan) async {
    if (!mounted) return;
    return showAutoCloseSuccessPopup(context, pesan);
  }
  String _formatTanggal(dynamic raw) => formatTanggal(raw);
  String? _getFotoUrl(dynamic raw) => getFotoUrl(raw);

  void _resetFilterRekap() {
    setState(() {
      _searchRekapCtrl.clear();
      _rekapDateRange = null;
      _rekapBulan = DateTime.now().month;
      _rekapTahun = DateTime.now().year;
      _filterRekapJabatan = 'Semua';
      _filterRekapStatus = 'Semua';
      _rekapOpenCards.clear();
    });
  }

  void _showCetakDialog({
    required String judul,
    required List<dynamic> grupList,
    required List<dynamic> dataList,
  }) {
    final bool hp = MediaQuery.of(context).size.width < 800;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: hp ? 8 : 24,
          vertical: hp ? 16 : 24,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1300),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                child: Row(
                  children: [
                    AppIcon('file-pdf', color: context.fg(Colors.indigo)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pratinjau Cetak: $judul',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      icon: const AppIcon('close', size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PT Victory International Futures - Cabang Malang',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Tanggal Cetak: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())} WIB  |  SOP Jam Kerja (Senin-Jumat): ${_jamMasukCtrl.text} s/d ${_jamPulangCtrl.text}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        'Filter Jabatan: $_filterRekapJabatan  |  Filter Status: $_filterRekapStatus  |  ${grupList.length} Akun  |  ${dataList.length} Record',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Periksa kembali data di bawah ini. Foto scan masuk/keluar akan ikut dicetak dalam ukuran kecil. Baris abu-abu = Sabtu/Minggu (libur).',
                        style: TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: context.fg(Colors.black54),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 14),
              Expanded(
                child: grupList.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada data presensi pada periode ini.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        itemCount: grupList.length,
                        itemBuilder: (c, i) {
                          final grup = grupList[i] as Map;
                          final List<dynamic> rows =
                              grup['rows'] as List<dynamic>;
                          final String nama = grup['nama'].toString();
                          final String jab = grup['jabatan'].toString();
                          final String idK = grup['id_Karyawan'].toString();
                          final int terlambat = grup['terlambat'] as int;
                          final int pulangCepat = (grup['pulangCepat'] ?? 0) as int;
                          final int lembur = grup['lembur'] as int;
                          final int izin = grup['izin'] as int;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 1.5,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: context.tint(Colors.indigo.shade100),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$nama ($jab) • ID: #$idK',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      _buildMiniBadge(
                                        'Periode: ${rows.length} Hari',
                                        Colors.indigo.shade700,
                                      ),
                                      _buildMiniBadge(
                                        'Hadir: ${grup['hadir']}',
                                        Colors.green.shade700,
                                      ),
                                      if (terlambat > 0)
                                        _buildMiniBadge(
                                          'Terlambat: $terlambat',
                                          Colors.orange.shade800,
                                        ),
                                      if (pulangCepat > 0)
                                        _buildMiniBadge(
                                          'Pulang Cepat: $pulangCepat',
                                          Colors.deepOrange.shade700,
                                        ),
                                      if (lembur > 0)
                                        _buildMiniBadge(
                                          'Lembur: $lembur',
                                          Colors.purple.shade700,
                                        ),
                                      if (izin > 0)
                                        _buildMiniBadge(
                                          'Izin/Sakit: $izin',
                                          Colors.blue.shade700,
                                        ),
                                      _buildMiniBadge(
                                        'Alpha: ${grup['alpha']}',
                                        Colors.red.shade700,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.tint(
                                        Colors.indigo.shade50,
                                      ),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(8),
                                      ),
                                    ),
                                    child: Text(
                                      'Tabel Riwayat Presensi Bulanan — $nama (ID: #$idK)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: context.fg(
                                          Colors.indigo.shade900,
                                        ),
                                      ),
                                    ),
                                  ),
                                  _buildTabelRekapRiwayat(rows),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Tutup'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: dataList.isEmpty
                          ? null
                          : () {
                              Navigator.pop(ctx);
                              _buatDanUnduhPdfRekap(
                                judul: judul,
                                grupList: grupList,
                                totalRecord: dataList.length,
                              );
                            },
                      icon: const AppIcon('download'),
                      label: const Text('Cetak / Unduh PDF'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _teksPdf(dynamic v) {
    var s = (v ?? '-').toString().trim();
    if (s.isEmpty) return '-';
    s = s
        .replaceAll('•', '-')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('’', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"');
    final sb = StringBuffer();
    for (final r in s.runes) {
      sb.write(r <= 255 ? String.fromCharCode(r) : '?');
    }
    return sb.toString();
  }

  Future<Uint8List?> _ambilFotoUntukPdf(dynamic rawPath) async {
    final String rawStr = _valOrDash(rawPath);
    if (rawStr == '-') return null;
    final String? url = _getFotoUrl(rawPath);
    if (url == null) return null;
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) return null;
      try {
        final decoded = img.decodeImage(res.bodyBytes);
        if (decoded == null) return res.bodyBytes;
        final kecil = decoded.width > 160
            ? img.copyResize(decoded, width: 160)
            : decoded;
        return Uint8List.fromList(img.encodeJpg(kecil, quality: 72));
      } catch (_) {
        return res.bodyBytes;
      }
    } catch (_) {
      return null;
    }
  }

  Future<void> _buatDanUnduhPdfRekap({
    required String judul,
    required List<dynamic> grupList,
    required int totalRecord,
  }) async {
    final ValueNotifier<String> status = ValueNotifier<String>(
      'Menyiapkan data...',
    );
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: status,
                  builder: (_, v, _) => Text(v),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final Set<String> daftarFoto = {};
      for (final g in grupList) {
        for (final r in (g as Map)['rows'] as List) {
          for (final k in ['foto_Scan_Masuk', 'foto_Scan_Keluar']) {
            final v = _valOrDash((r as Map)[k]);
            if (v != '-') daftarFoto.add(v);
          }
        }
      }
      final List<String> antrean = daftarFoto.toList();
      final Map<String, Uint8List> cacheFoto = {};
      int selesai = 0;
      const int paralel = 6;
      for (int i = 0; i < antrean.length; i += paralel) {
        final batch = antrean.skip(i).take(paralel).toList();
        final hasil = await Future.wait(batch.map(_ambilFotoUntukPdf));
        for (int j = 0; j < batch.length; j++) {
          if (hasil[j] != null) cacheFoto[batch[j]] = hasil[j]!;
        }
        selesai += batch.length;
        status.value = 'Mengambil foto scan... $selesai / ${antrean.length}';
        await Future<void>.delayed(Duration.zero);
      }

      status.value = 'Menyusun dokumen PDF...';
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final pdfx.PdfColor warnaHeader = pdfx.PdfColor.fromHex('#E0E0E0');
      final pdfx.PdfColor warnaAbu = pdfx.PdfColor.fromHex('#BDBDBD');
      final pdfx.PdfColor warnaAlpha = pdfx.PdfColor.fromHex('#FDECEF');
      final pdfx.PdfColor warnaIndigo = pdfx.PdfColor.fromHex('#E8EAF6');

      pw.Widget sel(
        String teks, {
        double size = 7,
        bool bold = false,
        pdfx.PdfColor? warna,
        pw.TextAlign align = pw.TextAlign.left,
      }) {
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3),
          child: pw.Text(
            _teksPdf(teks),
            textAlign: align,
            style: pw.TextStyle(
              fontSize: size,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: warna ?? pdfx.PdfColors.black,
            ),
          ),
        );
      }

      pw.Widget selFoto(dynamic rawPath) {
        final String key = _valOrDash(rawPath);
        final Uint8List? bytes = cacheFoto[key];
        if (bytes == null) return sel('-', align: pw.TextAlign.center);
        return pw.Padding(
          padding: const pw.EdgeInsets.all(3),
          child: pw.Center(
            child: pw.Image(
              pw.MemoryImage(bytes),
              width: 42,
              height: 42,
              fit: pw.BoxFit.contain,
            ),
          ),
        );
      }

      const kolom = [
        'ID Karyawan',
        'Tanggal',
        'Status',
        'Keterangan',
        'Foto Scan Masuk',
        'Jam Masuk',
        'Alamat Masuk',
        'Foto Scan Keluar',
        'Jam Keluar',
        'Alamat Keluar',
      ];
      final Map<int, pw.TableColumnWidth> lebar = {
        0: const pw.FixedColumnWidth(30),
        1: const pw.FixedColumnWidth(54),
        2: const pw.FixedColumnWidth(44),
        3: const pw.FixedColumnWidth(140),
        4: const pw.FixedColumnWidth(52),
        5: const pw.FixedColumnWidth(42),
        6: const pw.FixedColumnWidth(150),
        7: const pw.FixedColumnWidth(52),
        8: const pw.FixedColumnWidth(42),
        9: const pw.FixedColumnWidth(150),
      };

      final doc = pw.Document();
      final String tglCetak = DateFormat('yyyy-MM-dd HH:mm')
          .format(DateTime.now());

      final List<pw.Widget> isi = [
        pw.Text(
          'PT Victory International Futures - Cabang Malang',
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          _teksPdf(judul),
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          'Tanggal Cetak: $tglCetak WIB  |  SOP Jam Kerja (Senin-Jumat): ${_jamMasukCtrl.text} s/d ${_jamPulangCtrl.text}',
          style: const pw.TextStyle(fontSize: 8),
        ),
        pw.Text(
          'Filter Jabatan: $_filterRekapJabatan  |  Filter Status: $_filterRekapStatus  |  ${grupList.length} Akun  |  $totalRecord Record',
          style: const pw.TextStyle(fontSize: 8),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            pw.Container(width: 9, height: 9, color: warnaAbu),
            pw.SizedBox(width: 3),
            pw.Text(
              'Sabtu/Minggu (libur)',
              style: const pw.TextStyle(fontSize: 7),
            ),
            pw.SizedBox(width: 12),
            pw.Container(width: 9, height: 9, color: warnaAlpha),
            pw.SizedBox(width: 3),
            pw.Text('Alpha', style: const pw.TextStyle(fontSize: 7)),
          ],
        ),
        pw.SizedBox(height: 8),
      ];

      for (int gi = 0; gi < grupList.length; gi++) {
        final grup = grupList[gi] as Map;
        final List rows = grup['rows'] as List;
        final String nama = grup['nama'].toString();
        final String jab = grup['jabatan'].toString();
        final String idK = grup['id_Karyawan'].toString();

        if (gi > 0) isi.add(pw.NewPage());

        final List<String> badge = [
          'Periode: ${rows.length} Hari',
          'Hadir: ${grup['hadir']}',
          if ((grup['terlambat'] as int) > 0) 'Terlambat: ${grup['terlambat']}',
          if (((grup['pulangCepat'] ?? 0) as int) > 0)
            'Pulang Cepat: ${grup['pulangCepat']}',
          if ((grup['lembur'] as int) > 0) 'Lembur: ${grup['lembur']}',
          if ((grup['izin'] as int) > 0) 'Izin/Sakit: ${grup['izin']}',
          'Alpha: ${grup['alpha']}',
        ];

        isi.add(
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(6),
            color: warnaIndigo,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  _teksPdf('$nama ($jab) - ID: #$idK'),
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  badge.join('   |   '),
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ],
            ),
          ),
        );

        final List<pw.TableRow> barisTabel = [
          pw.TableRow(
            repeat: true,
            decoration: pw.BoxDecoration(color: warnaHeader),
            children: kolom
                .map(
                  (k) =>
                      sel(k, size: 7, bold: true, align: pw.TextAlign.center),
                )
                .toList(),
          ),
        ];

        for (final raw in rows) {
          final r = raw as Map;
          final String st = r['status'].toString();
          final String stLower = st.toLowerCase();
          final DateTime? tgl = DateTime.tryParse(r['tanggal'].toString());
          final bool akhirPekan =
              tgl != null &&
              (tgl.weekday == DateTime.saturday ||
                  tgl.weekday == DateTime.sunday);
          final bool isKosong = st == '-';

          pdfx.PdfColor warnaStatus = pdfx.PdfColor.fromHex('#616161');
          if (!isKosong) {
            if (stLower == 'alpha') {
              warnaStatus = pdfx.PdfColor.fromHex('#D32F2F');
            } else if (stLower == 'terlambat') {
              warnaStatus = pdfx.PdfColor.fromHex('#EF6C00');
            } else {
              warnaStatus = pdfx.PdfColor.fromHex('#388E3C');
            }
          }

          pdfx.PdfColor? warnaBaris;
          if (akhirPekan) {
            warnaBaris = warnaAbu;
          } else if (stLower == 'alpha') {
            warnaBaris = warnaAlpha;
          }

          barisTabel.add(
            pw.TableRow(
              decoration: warnaBaris != null
                  ? pw.BoxDecoration(color: warnaBaris)
                  : null,
              children: [
                sel(r['id_Karyawan'].toString(), bold: true),
                sel(r['tanggal'].toString(), bold: true),
                sel(st, bold: true, warna: warnaStatus),
                sel(r['keterangan'].toString()),
                selFoto(r['foto_Scan_Masuk']),
                sel(r['jam_Masuk'].toString()),
                sel(r['alamat_Masuk'].toString()),
                selFoto(r['foto_Scan_Keluar']),
                sel(r['jam_Keluar'].toString()),
                sel(r['alamat_Keluar'].toString()),
              ],
            ),
          );
        }

        isi.add(
          pw.Table(
            border: pw.TableBorder.all(
              color: pdfx.PdfColors.grey500,
              width: 0.5,
            ),
            columnWidths: lebar,
            defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
            children: barisTabel,
          ),
        );
      }

      doc.addPage(
        pw.MultiPage(
          pageFormat: pdfx.PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          footer: (ctx) => pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Halaman ${ctx.pageNumber} / ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 7),
            ),
          ),
          build: (ctx) => isi,
        ),
      );

      status.value = 'Menyimpan file PDF...';
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final Uint8List bytes = Uint8List.fromList(await doc.save());

      final String namaFile =
          'Rekap_Presensi_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}';
      await FileSaver.instance.saveFile(
        name: namaFile,
        bytes: bytes,
        ext: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;
      _showAutoCloseSuccessPopup(
        'PDF berhasil diunduh:\n$namaFile.pdf ($totalRecord record)',
      );
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat PDF: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _showExportExcelDialog(List<dynamic> dataList) {
    const List<String> kolomExcel = [
      'ID Karyawan',
      'Tanggal',
      'Status',
      'Keterangan',
      'Foto Scan Masuk',
      'Jam Masuk',
      'Alamat Masuk',
      'Foto Scan Keluar',
      'Jam Keluar',
      'Alamat Keluar',
    ];

    String bersih(dynamic v) {
      final t = (v ?? '-')
          .toString()
          .replaceAll(RegExp(r'[\t\r\n]+'), ' ')
          .trim();
      return t.isEmpty ? '-' : t;
    }

    final List<List<String>> barisExcel = dataList.map<List<String>>((raw) {
      final p = raw as Map;
      return [
        bersih(p['id_Karyawan']),
        bersih(p['tanggal']),
        bersih(p['status']),
        bersih(p['keterangan']),
        bersih(p['foto_Scan_Masuk']),
        bersih(p['jam_Masuk']),
        bersih(p['alamat_Masuk']),
        bersih(p['foto_Scan_Keluar']),
        bersih(p['jam_Keluar']),
        bersih(p['alamat_Keluar']),
      ];
    }).toList();

    final sb = StringBuffer();
    sb.writeln(kolomExcel.join('\t'));
    for (final r in barisExcel) {
      sb.writeln(r.join('\t'));
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            AppIcon('table', color: context.fg(Colors.green)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ekspor Data ke Excel (.CSV)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total Data Terfilter: ${dataList.length} Baris • 10 Kolom (siap di-paste ke Microsoft Excel)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: context.fg(Colors.green),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: context.appSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: context.tint(Colors.grey.shade300),
                    ),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        context.tint(Colors.green.shade50),
                      ),
                      headingRowHeight: 38,
                      dataRowMinHeight: 34,
                      dataRowMaxHeight: 52,
                      columnSpacing: 18,
                      horizontalMargin: 12,
                      border: TableBorder.all(
                        color: context.tint(Colors.grey.shade300),
                        width: 0.8,
                      ),
                      columns: kolomExcel
                          .map(
                            (c) => DataColumn(
                              label: Text(
                                c,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      rows: barisExcel
                          .map(
                            (r) => DataRow(
                              cells: r
                                  .map(
                                    (v) => DataCell(
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 240,
                                        ),
                                        child: Text(
                                          v,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: sb.toString()));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${dataList.length} baris data berhasil disalin! Buka Microsoft Excel lalu Paste (Ctrl+V) di sel A1, kolom akan otomatis rapi.',
                  ),
                  backgroundColor: Colors.green.shade700,
                ),
              );
            },
            icon: const AppIcon('copy', size: 16),
            label: const Text('Salin Data Excel (.CSV)'),
          ),
        ],
      ),
    );
  }

  Future<void> _unduhExcelRekap(
    List<dynamic> dataList, {
    List<dynamic>? grupList,
    String? judulRekap,
  }) async {
    final bool hasGrup = grupList != null && grupList.isNotEmpty;
    if (!hasGrup && dataList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data rekap untuk diunduh.')),
      );
      return;
    }

    const List<String> kolomBlok = [
      'Tanggal',
      'Nama',
      'Scan Masuk',
      'Terlambat',
      'Pulang Awal',
      'Scan Pulang',
      'Keterangan',
    ];

    try {
      final excel = xl.Excel.createExcel();
      const String namaSheet = 'Rekap Presensi';
      final xl.Sheet sheet = excel[namaSheet];
      excel.delete('Sheet1');
      excel.setDefaultSheet(namaSheet);

      xl.CellStyle buatStyle({
        String bgHex = '#FFFFFF',
        String fontHex = '#000000',
        bool bold = false,
        double? fontSize,
        xl.HorizontalAlign align = xl.HorizontalAlign.Left,
        bool withBorder = true,
      }) {
        final border = withBorder ? xl.Border(borderStyle: xl.BorderStyle.Thin) : null;
        return xl.CellStyle(
          bold: bold,
          fontSize: fontSize?.toInt(),
          fontColorHex: xl.ExcelColor.fromHexString(fontHex),
          horizontalAlign: align,
          verticalAlign: xl.VerticalAlign.Center,
          textWrapping: xl.TextWrapping.WrapText,
          backgroundColorHex: xl.ExcelColor.fromHexString(bgHex),
          leftBorder: border,
          rightBorder: border,
          topBorder: border,
          bottomBorder: border,
        );
      }

      final judulStyle = xl.CellStyle(
        bold: true,
        fontSize: 13,
        fontColorHex: xl.ExcelColor.fromHexString('#001E6C'),
        horizontalAlign: xl.HorizontalAlign.Left,
        verticalAlign: xl.VerticalAlign.Center,
      );

      final headerStyle = buatStyle(
        bgHex: '#D9D9D9',
        bold: true,
        align: xl.HorizontalAlign.Center,
      );

      final Map<String, xl.CellStyle> styleCenter = {
        'putih': buatStyle(bgHex: '#FFFFFF', align: xl.HorizontalAlign.Center),
        'merah': buatStyle(bgHex: '#FFC7CE', align: xl.HorizontalAlign.Center),
        'abu': buatStyle(bgHex: '#808080', align: xl.HorizontalAlign.Center),
      };
      final Map<String, xl.CellStyle> styleLeft = {
        'putih': buatStyle(bgHex: '#FFFFFF', align: xl.HorizontalAlign.Left),
        'merah': buatStyle(bgHex: '#FFC7CE', align: xl.HorizontalAlign.Left),
        'abu': buatStyle(bgHex: '#808080', align: xl.HorizontalAlign.Left),
      };

      final List<Map<String, dynamic>> blokKaryawan = [];
      if (hasGrup) {
        for (final g in grupList) {
          if (g is! Map) continue;
          final rows = (g['rows'] as List?) ?? [];
          if (rows.isEmpty) continue;
          blokKaryawan.add({
            'nama': (g['nama'] ?? '-').toString().trim(),
            'rows': rows,
          });
        }
      } else {
        final List<String> urutanId = [];
        final Map<String, List<dynamic>> grupMap = {};
        for (final raw in dataList) {
          final row = raw as Map;
          final id = (row['id_Karyawan'] ?? '').toString();
          if (!grupMap.containsKey(id)) {
            grupMap[id] = [];
            urutanId.add(id);
          }
          grupMap[id]!.add(row);
        }
        for (final id in urutanId) {
          final rows = grupMap[id]!;
          final nama = (rows.first['nama'] ?? '-').toString().trim();
          blokKaryawan.add({'nama': nama, 'rows': rows});
        }
      }

      if (blokKaryawan.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada data rekap untuk diunduh.')),
        );
        return;
      }

      String cleanVal(dynamic raw) {
        if (raw == null) return '';
        final s = raw.toString().trim();
        if (s == '-' || s.toLowerCase() == 'null') return '';
        return s;
      }

      String ekstrakKeteranganKhusus({
        required String rawKet,
        required String statusLower,
        required bool isWeekend,
      }) {
        final cleaned = cleanVal(rawKet);
        if (isWeekend && cleaned.isEmpty) return '';
        if (cleaned.isEmpty) {
          if (statusLower == 'izin') return 'Izin';
          if (statusLower == 'sakit') return 'Sakit';
          if (statusLower == 'alpha') return isWeekend ? '' : 'Alpha';
          return '';
        }

        final bagianKhusus = cleaned
            .split(' | ')
            .map((e) => e.trim())
            .where((part) {
              if (part.isEmpty) return false;
              final low = part.toLowerCase();
              if (low.startsWith('hadir tepat waktu')) return false;
              if (low.startsWith('pulang normal')) return false;
              return true;
            })
            .toList();

        return bagianKhusus.join(' | ');
      }

      final String teksJudul = (judulRekap != null && judulRekap.trim().isNotEmpty)
          ? judulRekap.trim()
          : (_filterRekapJabatan != 'Semua'
              ? 'REKAP PRESENSI KARYAWAN ($_filterRekapJabatan)'
              : 'REKAP PRESENSI KARYAWAN');

      sheet.merge(
        xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1),
        xl.CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: 1),
        customValue: xl.TextCellValue(teksJudul),
      );
      sheet
          .cell(xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
          .cellStyle = judulStyle;
      sheet.setRowHeight(1, 24);

      int rowIdx = 2;
      int totalBarisDiekspor = 0;
      double maxLenNama = 'Nama'.length.toDouble();
      double maxLenKet = 'Keterangan'.length.toDouble();

      for (int g = 0; g < blokKaryawan.length; g++) {
        final String namaKaryawanDefault = blokKaryawan[g]['nama'].toString();
        final List<dynamic> rows = blokKaryawan[g]['rows'] as List<dynamic>;

        sheet.setRowHeight(rowIdx, 22);
        for (int c = 0; c < kolomBlok.length; c++) {
          final cell = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: c, rowIndex: rowIdx),
          );
          cell.value = xl.TextCellValue(kolomBlok[c]);
          cell.cellStyle = headerStyle;
        }
        rowIdx++;

        for (int r = 0; r < rows.length; r++) {
          final row = rows[r] as Map;

          final String rawTgl = (row['tanggal'] ?? '')
              .toString()
              .trim()
              .split(' ')
              .first
              .split('T')
              .first;
          final DateTime? tglObj = DateTime.tryParse(rawTgl);
          final bool isWeekend = tglObj != null &&
              (tglObj.weekday == DateTime.saturday ||
                  tglObj.weekday == DateTime.sunday);
          final String tglDisplay = tglObj != null
              ? DateFormat('dd/MM/yyyy').format(tglObj)
              : rawTgl;

          final String namaRow = cleanVal(row['nama']).isNotEmpty
              ? cleanVal(row['nama'])
              : namaKaryawanDefault;
          if (namaRow.length > maxLenNama) {
            maxLenNama = namaRow.length.toDouble();
          }

          final String scanMasuk = cleanVal(row['jam_Masuk']);
          final String scanPulang = cleanVal(row['jam_Keluar']);

          final String statusLower =
              (row['status'] ?? '').toString().trim().toLowerCase();
          final String ketRaw = (row['keterangan'] ?? '').toString();
          final String ketLower = ketRaw.toLowerCase();

          final int nilaiTerlambat = ketLower.contains('terlambat') ? 1 : 0;
          final int nilaiPulangAwal = (ketLower.contains('pulang_cepat') ||
                  ketLower.contains('pulang awal') ||
                  ketLower.contains('pulang cepat'))
              ? 1
              : 0;

          final String ketDisplay = ekstrakKeteranganKhusus(
            rawKet: ketRaw,
            statusLower: statusLower,
            isWeekend: isWeekend,
          );
          if (ketDisplay.length > maxLenKet) {
            maxLenKet = ketDisplay.length.toDouble();
          }

          final String kategoriWarna;
          if (isWeekend) {
            kategoriWarna = 'abu';
          } else if (statusLower == 'alpha') {
            kategoriWarna = 'merah';
          } else {
            kategoriWarna = 'putih';
          }

          final cTgl = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIdx),
          );
          cTgl.value = xl.TextCellValue(tglDisplay);
          cTgl.cellStyle = styleCenter[kategoriWarna]!;

          final cNama = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIdx),
          );
          cNama.value = xl.TextCellValue(namaRow);
          cNama.cellStyle = styleLeft[kategoriWarna]!;

          final cMasuk = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: rowIdx),
          );
          cMasuk.value = xl.TextCellValue(scanMasuk);
          cMasuk.cellStyle = styleCenter[kategoriWarna]!;

          final cLate = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: rowIdx),
          );
          cLate.value = xl.IntCellValue(nilaiTerlambat);
          cLate.cellStyle = styleCenter[kategoriWarna]!;

          final cEarly = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: rowIdx),
          );
          cEarly.value = xl.IntCellValue(nilaiPulangAwal);
          cEarly.cellStyle = styleCenter[kategoriWarna]!;

          final cPulang = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: rowIdx),
          );
          cPulang.value = xl.TextCellValue(scanPulang);
          cPulang.cellStyle = styleCenter[kategoriWarna]!;

          final cKet = sheet.cell(
            xl.CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: rowIdx),
          );
          cKet.value = xl.TextCellValue(ketDisplay);
          cKet.cellStyle = styleLeft[kategoriWarna]!;

          rowIdx++;
          totalBarisDiekspor++;
        }

        if (g < blokKaryawan.length - 1) {
          rowIdx++;
        }
      }

      sheet.setColumnWidth(0, 14);
      sheet.setColumnWidth(1, (maxLenNama + 4).clamp(20.0, 34.0));
      sheet.setColumnWidth(2, 14);
      sheet.setColumnWidth(3, 12);
      sheet.setColumnWidth(4, 14);
      sheet.setColumnWidth(5, 14);
      sheet.setColumnWidth(6, (maxLenKet + 4).clamp(24.0, 52.0));

      final List<int>? bytes = excel.encode();
      if (bytes == null) throw Exception('Gagal membuat file Excel');

      final String namaFile =
          'Rekap_Presensi_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}';

      await FileSaver.instance.saveFile(
        name: namaFile,
        bytes: Uint8List.fromList(bytes),
        ext: 'xlsx',
        mimeType: MimeType.microsoftExcel,
      );

      if (!mounted) return;
      _showAutoCloseSuccessPopup(
        'Excel berhasil diunduh:\n$namaFile.xlsx (${blokKaryawan.length} karyawan, $totalBarisDiekspor baris)',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengunduh file Excel ($e). Menampilkan data untuk disalin manual.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
      _showExportExcelDialog(dataList);
    }
  }

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
          color: context.fg(color),
        ),
      ),
    );
  }

  String _valOrDash(dynamic val) {
    if (val == null) return '-';
    final s = val.toString().trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return '-';
    return s;
  }

  List<String> _generateTanggalSatuBulanPenuh(int year, int month) {
    final int lastDay = DateTime(year, month + 1, 0).day;
    final List<String> dates = [];
    for (int d = 1; d <= lastDay; d++) {
      final mm = month.toString().padLeft(2, '0');
      final dd = d.toString().padLeft(2, '0');
      dates.add('$year-$mm-$dd');
    }
    return dates;
  }

  List<String> _generateTanggalRentang(DateTime start, DateTime end) {
    final List<String> dates = [];
    DateTime cur = DateTime(start.year, start.month, start.day);
    final DateTime last = DateTime(end.year, end.month, end.day);
    while (!cur.isAfter(last)) {
      dates.add(DateFormat('yyyy-MM-dd').format(cur));
      cur = DateTime(cur.year, cur.month, cur.day + 1);
    }
    return dates;
  }

  Widget _buildFotoScanCell(dynamic rawFotoPath, String judulDialog) {
    final rawStr = _valOrDash(rawFotoPath);
    final url = _getFotoUrl(rawFotoPath);
    if (rawStr == '-' || url == null) {
      return Text(
        '-',
        style: TextStyle(
          color: context.fg(Colors.black54),
          fontWeight: FontWeight.bold,
        ),
      );
    }

    return InkWell(
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              judulDialog,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    url,
                    height: 240,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const AppIcon('image-off', size: 60),
                  ),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  rawStr,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.fg(Colors.black54),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.network(
              url,
              width: 28,
              height: 28,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const AppIcon('image-off', size: 18, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 135),
            child: Text(
              rawStr,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: context.fg(Colors.indigo.shade700),
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabelRekapRiwayat(List<dynamic> rows) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: context.tint(Colors.grey.shade300)),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            context.tint(Colors.grey.shade200),
          ),
          headingRowHeight: 40,
          dataRowMinHeight: 42,
          dataRowMaxHeight: 58,
          columnSpacing: 18,
          horizontalMargin: 12,
          border: TableBorder.all(
            color: context.tint(Colors.grey.shade300),
            width: 0.8,
          ),
          columns: const [
            DataColumn(
              label: Text(
                'ID Karyawan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Tanggal',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Status',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Keterangan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Foto Scan Masuk',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Jam Masuk',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Alamat Masuk',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Foto Scan Keluar',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Jam Keluar',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Alamat Keluar',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ],
          rows: rows.map((rawRow) {
            final r = rawRow as Map;
            final String statusStr = r['status'].toString();
            final String stLower = statusStr.toLowerCase();
            final bool isKosong = statusStr == '-';
            final bool isAlpha = stLower == 'alpha';
            final bool isTerlambat = stLower == 'terlambat';

            final DateTime? tglBaris = DateTime.tryParse(
              r['tanggal'].toString(),
            );
            final bool isAkhirPekan =
                tglBaris != null &&
                (tglBaris.weekday == DateTime.saturday ||
                    tglBaris.weekday == DateTime.sunday);

            Color statusColor = context.fg(Colors.black54);
            if (!isKosong) {
              if (isAlpha) {
                statusColor = Colors.red.shade700;
              } else if (isTerlambat) {
                statusColor = Colors.orange.shade800;
              } else {
                statusColor = Colors.green.shade700;
              }
            }

            return DataRow(
              color: WidgetStateProperty.all(
                isAkhirPekan
                    ? context.tint(Colors.grey.shade400)
                    : isKosong
                    ? context.tint(Colors.grey.shade50)
                    : (isAlpha
                          ? context
                                .tint(Colors.red.shade50)
                                .withValues(alpha: 0.35)
                          : context.appSurface),
              ),
              cells: [
                DataCell(
                  Text(
                    r['id_Karyawan'].toString(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    r['tanggal'].toString(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    statusStr,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: context.fg(statusColor),
                    ),
                  ),
                ),
                DataCell(
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      r['keterangan'].toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
                DataCell(
                  _buildFotoScanCell(
                    r['foto_Scan_Masuk'],
                    'Foto Scan Masuk (${r['tanggal']})',
                  ),
                ),
                DataCell(
                  Text(
                    r['jam_Masuk'].toString(),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                DataCell(
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 210),
                    child: Text(
                      r['alamat_Masuk'].toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
                DataCell(
                  _buildFotoScanCell(
                    r['foto_Scan_Keluar'],
                    'Foto Scan Keluar (${r['tanggal']})',
                  ),
                ),
                DataCell(
                  Text(
                    r['jam_Keluar'].toString(),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                DataCell(
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 210),
                    child: Text(
                      r['alamat_Keluar'].toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildRekapStadiumBadge({
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: color,
              height: 1,
            ),
          ),
          const SizedBox(width: 4.5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRekapPill({
    required String label,
    required Color bg,
    required Color text,
    required Color border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const namaBulanList = [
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

    final int activeMonth = _rekapDateRange != null
        ? _rekapDateRange!.start.month
        : _rekapBulan;
    final int activeYear = _rekapDateRange != null
        ? _rekapDateRange!.start.year
        : _rekapTahun;

    final List<String> seluruhTanggalBulanIni = _rekapDateRange != null
        ? _generateTanggalRentang(_rekapDateRange!.start, _rekapDateRange!.end)
        : _generateTanggalSatuBulanPenuh(activeYear, activeMonth);

    final presensiMapByKarTgl = {};
    for (var raw in _presensiList) {
      final p = raw as Map;
      final idK = (p['id_Karyawan'] ?? '').toString();
      final tgl = _formatTanggal(p['tanggal']);
      if (idK.isNotEmpty && tgl != '-') {
        presensiMapByKarTgl['${idK}_$tgl'] = p;
      }
    }

    final query = _searchRekapCtrl.text.trim().toLowerCase();

    final List<dynamic> daftarGrupKaryawan = [];
    final List<dynamic> dataGabunganUntukEkspor = [];

    int totHadir = 0;
    int totLate = 0;
    int totIzin = 0;
    int totAlpha = 0;
    int totPulangCepat = 0;
    int totLembur = 0;

    for (var rawK in _karyawanList) {
      final k = rawK as Map;
      final String idKar = (k['id_Karyawan'] ?? '').toString();
      final String nama = (k['nama'] ?? '-').toString();
      final String jabatan = (k['jabatan'] ?? 'FP').toString();
      final String? fotoProfilUrl = _getFotoUrl(
        k['foto_wajah'] ?? k['foto_Wajah'],
      );

      if (_filterRekapJabatan != 'Semua' && jabatan != _filterRekapJabatan) {
        continue;
      }

      final List<dynamic> barisSatuBulan = [];
      int hadir = 0, terlambat = 0, pulangCepat = 0, lembur = 0, izin = 0, alpha = 0;

      for (final String tgl in seluruhTanggalBulanIni) {
        if (_rekapDateRange != null) {
          final startStr = DateFormat('yyyy-MM-dd')
              .format(_rekapDateRange!.start);
          final endStr = DateFormat('yyyy-MM-dd').format(_rekapDateRange!.end);
          if (tgl.compareTo(startStr) < 0 || tgl.compareTo(endStr) > 0) {
            continue;
          }
        }

        final existing = presensiMapByKarTgl['${idKar}_$tgl'];

        final bool adaPresensiValid =
            existing != null &&
            (_valOrDash(existing['jam_Masuk']) != '-' ||
                _valOrDash(existing['status']) != '-');

        final String ketVal = adaPresensiValid
            ? _valOrDash(existing['keterangan'])
            : '-';
        final String fotoMasukVal = adaPresensiValid
            ? _valOrDash(existing['foto_Scan_Masuk'])
            : '-';
        final String fotoKeluarVal = adaPresensiValid
            ? _valOrDash(existing['foto_Scan_Keluar'])
            : '-';
        final String statusVal = adaPresensiValid
            ? _valOrDash(existing['status'])
            : '-';
        final String alamatMasukVal = adaPresensiValid
            ? _valOrDash(existing['alamat_Masuk'])
            : '-';
        final String alamatKeluarVal = adaPresensiValid
            ? _valOrDash(existing['alamat_Keluar'])
            : '-';
        final String jamMasukVal = adaPresensiValid
            ? _valOrDash(existing['jam_Masuk'])
            : '-';
        final String jamKeluarVal = adaPresensiValid
            ? _valOrDash(existing['jam_Keluar'])
            : '-';

        final stLower = statusVal.toLowerCase();
        final ketLower = ketVal.toLowerCase();
        if (stLower == 'alpha') {
          alpha++;
        } else if (stLower == 'izin' || stLower == 'sakit') {
          izin++;
        } else if (stLower == 'terlambat' || ketLower.contains('terlambat')) {
          terlambat++;
          if (ketLower.contains('lembur')) lembur++;
        } else if (stLower == 'hadir') {
          hadir++;
          if (ketLower.contains('lembur')) lembur++;
        }

        if (ketLower.contains('pulang_cepat') ||
            ketLower.contains('pulang awal') ||
            ketLower.contains('pulang cepat')) {
          pulangCepat++;
        }

        if (_filterRekapStatus != 'Semua') {
          if (_filterRekapStatus == 'Hadir' &&
              (stLower != 'hadir' || ketLower.contains('terlambat'))) {
            continue;
          }
          if (_filterRekapStatus == 'Terlambat' &&
              stLower != 'terlambat' &&
              !ketLower.contains('terlambat')) {
            continue;
          }
          if (_filterRekapStatus == 'Pulang Cepat' &&
              !ketLower.contains('pulang_cepat') &&
              !ketLower.contains('pulang awal') &&
              !ketLower.contains('pulang cepat')) {
            continue;
          }
          if (_filterRekapStatus == 'Lembur' && !ketLower.contains('lembur')) {
            continue;
          }
          if (_filterRekapStatus == 'Izin/Sakit' &&
              stLower != 'izin' &&
              stLower != 'sakit') {
            continue;
          }
          if (_filterRekapStatus == 'Alpha' && stLower != 'alpha') {
            continue;
          }
        }

        if (query.isNotEmpty) {
          final cocok =
              nama.toLowerCase().contains(query) ||
              idKar.toLowerCase().contains(query) ||
              jabatan.toLowerCase().contains(query) ||
              tgl.contains(query) ||
              statusVal.toLowerCase().contains(query) ||
              ketLower.contains(query) ||
              alamatMasukVal.toLowerCase().contains(query);
          if (!cocok) continue;
        }

        final rowMap = {
          'id_Karyawan': idKar,
          'nama': nama,
          'jabatan': jabatan,
          'keterangan': ketVal,
          'foto_Scan_Masuk': fotoMasukVal,
          'foto_Scan_Keluar': fotoKeluarVal,
          'status': statusVal,
          'alamat_Masuk': alamatMasukVal,
          'alamat_Keluar': alamatKeluarVal,
          'tanggal': tgl,
          'jam_Masuk': jamMasukVal,
          'jam_Keluar': jamKeluarVal,
          'koordinat_Gps_Masuk': adaPresensiValid
              ? _valOrDash(existing['koordinat_Gps_Masuk'])
              : '-',
          'koordinat_Gps_Keluar': adaPresensiValid
              ? _valOrDash(existing['koordinat_Gps_Keluar'])
              : '-',
        };

        barisSatuBulan.add(rowMap);
        dataGabunganUntukEkspor.add(rowMap);
      }

      if (barisSatuBulan.isNotEmpty) {
        totHadir += hadir;
        totLate += terlambat;
        totIzin += izin;
        totAlpha += alpha;
        totPulangCepat += pulangCepat;
        totLembur += lembur;

        daftarGrupKaryawan.add({
          'id_Karyawan': idKar,
          'nama': nama,
          'jabatan': jabatan,
          'foto_profil': fotoProfilUrl,
          'hadir': hadir,
          'terlambat': terlambat,
          'pulangCepat': pulangCepat,
          'lembur': lembur,
          'izin': izin,
          'alpha': alpha,
          'rows': barisSatuBulan,
        });
      }
    }

    final String labelPeriode = _rekapDateRange != null
        ? '${DateFormat('yyyy-MM-dd').format(_rekapDateRange!.start)} s/d ${DateFormat('yyyy-MM-dd').format(_rekapDateRange!.end)}'
        : '1 Bulan Penuh: ${namaBulanList[activeMonth - 1]} $activeYear (${seluruhTanggalBulanIni.first} s/d ${seluruhTanggalBulanIni.last})';

    final String labelPeriodeSingkat = _rekapDateRange != null
        ? '${DateFormat('dd/MM/yyyy').format(_rekapDateRange!.start)} - ${DateFormat('dd/MM/yyyy').format(_rekapDateRange!.end)}'
        : '${namaBulanList[activeMonth - 1]} $activeYear';

    final int jumlahFilterRekap =
        (_rekapDateRange != null ? 1 : 0) +
        (_filterRekapJabatan != 'Semua' ? 1 : 0) +
        (_filterRekapStatus != 'Semua' ? 1 : 0);
    final bool adaFilterRekapAktif =
        jumlahFilterRekap > 0 || _searchRekapCtrl.text.isNotEmpty;

    final int totalHadir = totHadir;
    final int totalTerlambat = totLate;
    final int totalPulangCepat = totPulangCepat;
    final int totalLembur = totLembur;
    final int totalIzinSakit = totIzin;
    final int totalAlpha = totAlpha;

    final int totalDone = totalHadir + totalTerlambat + totalIzinSakit + totalAlpha;
    final String rateStr = totalDone > 0
        ? '${(((totalHadir + totalTerlambat) / totalDone) * 100).round()}%'
        : '0%';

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
                                  'Rekap Presensi',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Laporan kehadiran bulanan & ekspor payroll',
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
            offset: const Offset(0, -36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF001E6C).withValues(alpha: 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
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
                            rateStr,
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF001E6C),
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'tingkat kehadiran',
                                    softWrap: true,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF001E6C),
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${daftarGrupKaryawan.length} akun • $labelPeriodeSingkat',
                                    maxLines: 1,
                                    softWrap: true,
                                    overflow: TextOverflow.ellipsis,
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
                        color: const Color(0xFFF0F6FC),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF035397)
                              .withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        '${dataGabunganUntukEkspor.length} baris',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF035397),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    height: 10,
                    color: const Color(0xFFE2E8F0),
                    child: (totalHadir +
                                totalTerlambat +
                                totalPulangCepat +
                                totalLembur +
                                totalIzinSakit +
                                totalAlpha) ==
                            0
                        ? null
                        : Row(
                            children: [
                              if (totalHadir > 0)
                                Expanded(
                                  flex: totalHadir,
                                  child: Container(
                                    color: Colors.green.shade600,
                                  ),
                                ),
                              if (totalTerlambat > 0)
                                Expanded(
                                  flex: totalTerlambat,
                                  child: Container(
                                    color: Colors.amber.shade700,
                                  ),
                                ),
                              if (totalPulangCepat > 0)
                                Expanded(
                                  flex: totalPulangCepat,
                                  child: Container(
                                    color: Colors.deepOrange.shade600,
                                  ),
                                ),
                              if (totalLembur > 0)
                                Expanded(
                                  flex: totalLembur,
                                  child: Container(
                                    color: Colors.purple.shade600,
                                  ),
                                ),
                              if (totalIzinSakit > 0)
                                Expanded(
                                  flex: totalIzinSakit,
                                  child: Container(
                                    color: Colors.blue.shade600,
                                  ),
                                ),
                              if (totalAlpha > 0)
                                Expanded(
                                  flex: totalAlpha,
                                  child: Container(
                                    color: Colors.red.shade600,
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildRekapStadiumBadge(
                      label: 'Hadir',
                      count: totalHadir,
                      color: Colors.green.shade600,
                    ),
                    _buildRekapStadiumBadge(
                      label: 'Terlambat',
                      count: totalTerlambat,
                      color: Colors.amber.shade700,
                    ),
                    _buildRekapStadiumBadge(
                      label: 'Pulang Cepat',
                      count: totalPulangCepat,
                      color: Colors.deepOrange.shade600,
                    ),
                    _buildRekapStadiumBadge(
                      label: 'Lembur',
                      count: totalLembur,
                      color: Colors.purple.shade600,
                    ),
                    _buildRekapStadiumBadge(
                      label: 'Izin/Sakit',
                      count: totalIzinSakit,
                      color: Colors.blue.shade600,
                    ),
                    _buildRekapStadiumBadge(
                      label: 'Alpha',
                      count: totalAlpha,
                      color: Colors.red.shade600,
                    ),
                  ],
                ),
              ],
            ),
          ),

          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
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
                        color: const Color(0xFF001E6C).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: AppIcon(
                          'calendar-days',
                          size: 16,
                          color: Color(0xFF001E6C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Rekap Presensi • $labelPeriodeSingkat',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF001E6C),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: _searchRekapCtrl,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF001E6C),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari nama, ID, jabatan, status...',
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: AppIcon(
                        'search',
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    suffixIcon: _searchRekapCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const AppIcon(
                              'close',
                              size: 16,
                              color: Color(0xFF64748B),
                            ),
                            onPressed: () {
                              _searchRekapCtrl.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF035397),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${daftarGrupKaryawan.length} akun • ${dataGabunganUntukEkspor.length} baris',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF035397),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (adaFilterRekapAktif)
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: _resetFilterRekap,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  AppIcon(
                                    'filter-x',
                                    size: 14,
                                    color: Color(0xFFDC2626),
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'Reset',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => setState(
                            () => _filterRekapTerbuka = !_filterRekapTerbuka,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                const Text(
                                  'Filter lanjutan',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF035397),
                                  ),
                                ),
                                if (jumlahFilterRekap > 0) ...[
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF035397),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$jumlahFilterRekap',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 2),
                                AnimatedRotation(
                                  turns: _filterRekapTerbuka ? 0.5 : 0.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: const AppIcon.duotone(
                                    SolarIconsBoldDuotone.altArrowDown,
                                    size: 18,
                                    color: Color(0xFFE8630A),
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

                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  child: _filterRekapTerbuka
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: DropdownButtonFormField<int>(
                                    isExpanded: true,
                                    key: ValueKey('rk_bulan_$_rekapBulan'),
                                    initialValue: _rekapBulan,
                                    isDense: true,
                                    icon: const AppIcon.duotone(
                                      SolarIconsBoldDuotone.altArrowDown,
                                      size: 18,
                                      color: Color(0xFFE8630A),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF001E6C),
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Pilih bulan (1 bulan penuh)',
                                      labelStyle: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF035397),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF035397),
                                          width: 1.2,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF001E6C),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    items: List.generate(12, (idx) {
                                      return DropdownMenuItem(
                                        value: idx + 1,
                                        child: Text(
                                          namaBulanList[idx],
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      );
                                    }),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() {
                                          _rekapBulan = val;
                                          _rekapDateRange = null;
                                          _rekapOpenCards.clear();
                                        });
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 1,
                                  child: DropdownButtonFormField<int>(
                                    isExpanded: true,
                                    key: ValueKey('rk_tahun_$_rekapTahun'),
                                    initialValue: _rekapTahun,
                                    isDense: true,
                                    icon: const AppIcon.duotone(
                                      SolarIconsBoldDuotone.altArrowDown,
                                      size: 18,
                                      color: Color(0xFFE8630A),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF001E6C),
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Tahun',
                                      labelStyle: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF035397),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF035397),
                                          width: 1.2,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF001E6C),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    items: [2025, 2026, 2027, 2028, 2029, 2030]
                                        .map((y) {
                                          return DropdownMenuItem(
                                            value: y,
                                            child: Text(
                                              '$y',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          );
                                        })
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() {
                                          _rekapTahun = val;
                                          _rekapDateRange = null;
                                          _rekapOpenCards.clear();
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: _rekapDateRange != null
                                          ? const Color(0xFFF0F6FC)
                                          : Colors.white,
                                      foregroundColor: const Color(0xFF001E6C),
                                      side: BorderSide(
                                        color: _rekapDateRange != null
                                            ? const Color(0xFF035397)
                                            : const Color(0xFFCBD5E1),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 10,
                                      ),
                                    ),
                                    onPressed: () async {
                                      final picked = await showDateRangePicker(
                                        context: context,
                                        firstDate: DateTime(2024),
                                        lastDate: DateTime(2030),
                                        initialDateRange: _rekapDateRange,
                                      );
                                      if (picked != null) {
                                        setState(() {
                                          _rekapDateRange = picked;
                                          _rekapOpenCards.clear();
                                        });
                                      }
                                    },
                                    icon: const AppIcon(
                                      'calendar-days',
                                      size: 16,
                                      color: Color(0xFF035397),
                                    ),
                                    label: Text(
                                      _rekapDateRange == null
                                          ? 'Filter rentang tanggal'
                                          : '${DateFormat('dd/MM/yyyy').format(_rekapDateRange!.start)} - ${DateFormat('dd/MM/yyyy').format(_rekapDateRange!.end)}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF001E6C),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                if (_rekapDateRange != null) ...[
                                  const SizedBox(width: 8),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () {
                                      setState(() {
                                        _rekapDateRange = null;
                                        _rekapOpenCards.clear();
                                      });
                                    },
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF2F2),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFFECACA),
                                        ),
                                      ),
                                      child: const Center(
                                        child: AppIcon(
                                          'close',
                                          size: 16,
                                          color: Color(0xFFB91C1C),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 10),

                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    key: ValueKey(
                                      'rk_jab_$_filterRekapJabatan',
                                    ),
                                    initialValue: _filterRekapJabatan,
                                    isDense: true,
                                    icon: const AppIcon.duotone(
                                      SolarIconsBoldDuotone.altArrowDown,
                                      size: 18,
                                      color: Color(0xFFE8630A),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF001E6C),
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Filter jabatan',
                                      labelStyle: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF035397),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF035397),
                                          width: 1.2,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF001E6C),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    items:
                                        const [
                                          'Semua',
                                          'FP',
                                          'Asman',
                                          'MM',
                                          'CMM',
                                          'BDM',
                                        ].map((j) {
                                          return DropdownMenuItem(
                                            value: j,
                                            child: Text(
                                              j,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _filterRekapJabatan = v);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    key: ValueKey('rk_st_$_filterRekapStatus'),
                                    initialValue: _filterRekapStatus,
                                    isDense: true,
                                    icon: const AppIcon.duotone(
                                      SolarIconsBoldDuotone.altArrowDown,
                                      size: 18,
                                      color: Color(0xFFE8630A),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF001E6C),
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Filter status',
                                      labelStyle: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF035397),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF035397),
                                          width: 1.2,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF001E6C),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    items:
                                        const [
                                          'Semua',
                                          'Hadir',
                                          'Terlambat',
                                          'Pulang Cepat',
                                          'Lembur',
                                          'Izin/Sakit',
                                          'Alpha',
                                        ].map((s) {
                                          return DropdownMenuItem(
                                            value: s,
                                            child: Text(
                                              s,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _filterRekapStatus = v);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : const SizedBox(width: double.infinity),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF001E6C),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () => _showCetakDialog(
                          judul: 'Laporan Rekap Presensi ($labelPeriode)',
                          grupList: daftarGrupKaryawan,
                          dataList: dataGabunganUntukEkspor,
                        ),
                        icon: const AppIcon(
                          'file-pdf',
                          size: 16,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Ekspor PDF',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF047857),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () => _unduhExcelRekap(
                          dataGabunganUntukEkspor,
                          grupList: daftarGrupKaryawan,
                          judulRekap: _filterRekapJabatan != 'Semua'
                              ? 'REKAP PRESENSI KARYAWAN ($_filterRekapJabatan) • $labelPeriodeSingkat'
                              : 'REKAP PRESENSI KARYAWAN • $labelPeriodeSingkat',
                        ),
                        icon: const AppIcon(
                          'table',
                          size: 16,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Ekspor Excel',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: daftarGrupKaryawan.isEmpty
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 32,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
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
                        const Text(
                          'Tidak ada data rekap',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF001E6C),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Coba ubah kata kunci, jabatan, status, atau periode.',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF001E6C),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            elevation: 0,
                          ),
                          onPressed: _resetFilterRekap,
                          child: const Text(
                            'Atur ulang filter',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (final grup in daftarGrupKaryawan) ...[
                        () {
                          final String idKar = grup['id_Karyawan'].toString();
                          final String nama = grup['nama'].toString();
                          final String jabatan = grup['jabatan'].toString();
                          final String? fotoProfilUrl = grup['foto_profil']
                              ?.toString();
                          final List<dynamic> rows =
                              grup['rows'] as List<dynamic>;

                          final int hadir = grup['hadir'] as int;
                          final int terlambat = grup['terlambat'] as int;
                          final int pulangCepat = (grup['pulangCepat'] ?? 0) as int;
                          final int lembur = grup['lembur'] as int;
                          final int izin = grup['izin'] as int;
                          final int alpha = grup['alpha'] as int;

                          final bool isOpen = _rekapOpenCards.contains(idKar);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF001E6C)
                                      .withValues(alpha: 0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (isOpen) {
                                        _rekapOpenCards.remove(idKar);
                                      } else {
                                        _rekapOpenCards.add(idKar);
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: const Color(
                                            0xFF001E6C,
                                          ),
                                          child: ClipOval(
                                            child:
                                                (fotoProfilUrl != null &&
                                                    fotoProfilUrl.isNotEmpty)
                                                ? Image.network(
                                                    fotoProfilUrl,
                                                    width: 40,
                                                    height: 40,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, _, _) => Text(
                                                      nama.length >= 2
                                                          ? nama
                                                                .substring(0, 2)
                                                                .toUpperCase()
                                                          : nama.toUpperCase(),
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  )
                                                : Text(
                                                    nama.length >= 2
                                                        ? nama
                                                              .substring(0, 2)
                                                              .toUpperCase()
                                                        : nama.toUpperCase(),
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              RichText(
                                                text: TextSpan(
                                                  text: nama,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF001E6C),
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text: ' ($jabatan)',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Color(
                                                          0xFF475569,
                                                        ),
                                                      ),
                                                    ),
                                                    TextSpan(
                                                      text: ' • ID: #$idKar',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Color(
                                                          0xFF035397,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Wrap(
                                                spacing: 4,
                                                runSpacing: 4,
                                                children: [
                                                  _buildRekapPill(
                                                    label:
                                                        'Periode: ${rows.length} Hari',
                                                    bg: const Color(0xFFF0F6FC),
                                                    text: const Color(
                                                      0xFF035397,
                                                    ),
                                                    border: const Color(
                                                      0xFF035397,
                                                    ).withValues(alpha: 0.2),
                                                  ),
                                                  _buildRekapPill(
                                                    label: 'Hadir: $hadir',
                                                    bg: const Color(0xFFECFDF5),
                                                    text: const Color(
                                                      0xFF047857,
                                                    ),
                                                    border: const Color(
                                                      0xFFA7F3D0,
                                                    ),
                                                  ),
                                                  if (terlambat > 0)
                                                    _buildRekapPill(
                                                      label:
                                                          'Terlambat: $terlambat',
                                                      bg: const Color(
                                                        0xFFFFFBEB,
                                                      ),
                                                      text: const Color(
                                                        0xFFB45309,
                                                      ),
                                                      border: const Color(
                                                        0xFFFDE68A,
                                                      ),
                                                    ),
                                                  if (pulangCepat > 0)
                                                    _buildRekapPill(
                                                      label: 'Pulang Cepat: $pulangCepat',
                                                      bg: const Color(0xFFFFF7ED),
                                                      text: Colors.deepOrange.shade700,
                                                      border: const Color(0xFFFFEDD5),
                                                    ),
                                                  if (lembur > 0)
                                                    _buildRekapPill(
                                                      label: 'Lembur: $lembur',
                                                      bg: const Color(
                                                        0xFFF5F3FF,
                                                      ),
                                                      text: const Color(
                                                        0xFF6D28D9,
                                                      ),
                                                      border: const Color(
                                                        0xFFDDD6FE,
                                                      ),
                                                    ),
                                                  if (izin > 0)
                                                    _buildRekapPill(
                                                      label:
                                                          'Izin/Sakit: $izin',
                                                      bg: const Color(
                                                        0xFFEFF6FF,
                                                      ),
                                                      text: const Color(
                                                        0xFF1D4ED8,
                                                      ),
                                                      border: const Color(
                                                        0xFFBFDBFE,
                                                      ),
                                                    ),
                                                  _buildRekapPill(
                                                    label: 'Alpha: $alpha',
                                                    bg: const Color(0xFFFEF2F2),
                                                    text: const Color(
                                                      0xFFB91C1C,
                                                    ),
                                                    border: const Color(
                                                      0xFFFECACA,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        AnimatedRotation(
                                          turns: isOpen ? 0.5 : 0.0,
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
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
                                if (isOpen) ...[
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFE2E8F0),
                                  ),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 12,
                                    ),
                                    color: const Color(0xFFF0F6FC),
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          'Tabel Riwayat Presensi Bulanan — $nama (ID: #$idKar)',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF001E6C),
                                          ),
                                        ),
                                        const Text(
                                          '↔ Geser tabel • Baris abu-abu = Sabtu/Minggu (libur)',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontStyle: FontStyle.italic,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _buildTabelRekapRiwayat(rows),
                                ],
                              ],
                            ),
                          );
                        }(),
                      ],
                    ],
                  ),
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
