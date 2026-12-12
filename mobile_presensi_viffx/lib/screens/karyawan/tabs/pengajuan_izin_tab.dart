import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/bukti_surat_viewer.dart';
import '../../../widgets/success_toast.dart';
import '../karyawan_helpers.dart';

class PengajuanIzinTab extends StatefulWidget {
  final Map<String, dynamic> profilKaryawan;
  final List<dynamic> riwayatList;
  final List<dynamic> izinList;
  final Future<void> Function() onRefreshData;
  final int initialSubTab;

  const PengajuanIzinTab({
    super.key,
    required this.profilKaryawan,
    required this.riwayatList,
    required this.izinList,
    required this.onRefreshData,
    this.initialSubTab = 0,
  });

  @override
  State<PengajuanIzinTab> createState() => PengajuanIzinTabState();
}

class PengajuanIzinTabState extends State<PengajuanIzinTab> {
  late int _subTabIzin;
  String _jenisIzin = 'Izin';
  final TextEditingController _alasanIzinController = TextEditingController();
  XFile? _fileSurat;
  String? _tanggalIzinDipilih;
  String _filterStatusIzinKar = 'Semua';
  bool _isLoading = false;

  static const int _batasSusulanHari = 2;

  @override
  void initState() {
    super.initState();
    _subTabIzin = widget.initialSubTab;
  }

  @override
  void dispose() {
    _alasanIzinController.dispose();
    super.dispose();
  }

  void setSubTab(int index) {
    if (mounted) {
      setState(() => _subTabIzin = index);
    }
  }

  int _selisihHari(DateTime target) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(target.year, target.month, target.day);
    return today.difference(targetDate).inDays;
  }

  List<Map<String, String>> _getOpsiTanggalPengajuanIzin() {
    const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final List<Map<String, String>> opsi = [];

    for (int mundur = 0; mundur <= _batasSusulanHari; mundur++) {
      final d = DateTime(today.year, today.month, today.day - mundur);
      final tglStr = DateFormat('yyyy-MM-dd').format(d);
      final hariStr = namaHari[d.weekday - 1];

      if (mundur == 0) {
        if (d.weekday != DateTime.saturday && d.weekday != DateTime.sunday) {
          opsi.add({'tanggal': tglStr, 'label': 'Hari Ini — $hariStr, $tglStr'});
        }
        continue;
      }

      if (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) continue;

      if (_selisihHari(d) > _batasSusulanHari) break;

      final sudahAdaPengajuan = widget.izinList.any((raw) {
        if (raw is! Map) return false;
        final jenis = (raw['jenis_Izin'] ?? '').toString().toLowerCase().trim();
        return formatTanggal(raw['tanggal_Pengajuan']) == tglStr &&
            (jenis == 'izin' || jenis == 'sakit');
      });
      if (sudahAdaPengajuan) continue;

      final adalahAlpha = widget.riwayatList.any((raw) {
        if (raw is! Map) return false;
        return formatTanggal(raw['tanggal']) == tglStr &&
            getStatusLabel(Map<dynamic, dynamic>.from(raw)) == 'Alpha';
      });
      if (adalahAlpha) {
        opsi.add({
          'tanggal': tglStr,
          'label': 'Susulan Pengganti Alpha — $hariStr, $tglStr',
        });
      }
    }
    return opsi;
  }

  String? _tanggalIzinTerpilihValid(List<Map<String, String>> opsi) {
    if (opsi.isEmpty) return null;
    return opsi.any((o) => o['tanggal'] == _tanggalIzinDipilih)
        ? _tanggalIzinDipilih
        : opsi.first['tanggal'];
  }

  Future<void> _submitPengajuanIzin() async {
    await widget.onRefreshData();
    if (!mounted) return;

    final opsiTanggal = _getOpsiTanggalPengajuanIzin();
    final tanggalTarget = _tanggalIzinTerpilihValid(opsiTanggal);
    if (tanggalTarget == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pengajuan ditolak: Tidak ada tanggal yang dapat diajukan (hari ini libur akhir pekan dan tidak ada Alpha yang dapat disusulkan)!',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final tanggalHariIni = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final bool isSusulan = tanggalTarget != tanggalHariIni;
    final String labelTanggal = isSusulan ? 'tanggal $tanggalTarget' : 'hari ini';

    final sudahAjukan = widget.izinList.any((raw) {
      final item = Map<dynamic, dynamic>.from(raw as Map);
      final tgl = formatTanggal(item['tanggal_Pengajuan']);
      final jenis = (item['jenis_Izin'] ?? '').toString().toLowerCase().trim();
      return tgl == tanggalTarget && (jenis == 'izin' || jenis == 'sakit');
    });

    if (sudahAjukan) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pengajuan ditolak: Anda sudah mengajukan izin/sakit untuk tidak masuk kerja $labelTanggal!',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    for (var raw in widget.riwayatList) {
      final item = Map<dynamic, dynamic>.from(raw as Map);
      if (formatTanggal(item['tanggal']) == tanggalTarget &&
          item['jam_Masuk'] != null &&
          item['jam_Masuk'].toString().trim().isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pengajuan ditolak: Anda sudah melakukan presensi masuk $labelTanggal!'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    if (_alasanIzinController.text.trim().isEmpty || _fileSurat == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alasan dan foto bukti surat wajib diisi!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiService.baseUrl}/izin/ajukan'),
      );

      request.fields['id_Karyawan'] = widget.profilKaryawan['id_Karyawan'].toString();
      request.fields['jenis_Izin'] = _jenisIzin;
      request.fields['alasan'] = _alasanIzinController.text.trim();
      request.fields['tanggal_Pengajuan'] = tanggalTarget;

      final bytes = await _fileSurat!.readAsBytes();
      request.files.add(http.MultipartFile.fromBytes(
        'bukti_Surat',
        bytes,
        filename: _fileSurat!.name,
      ));

      final response = await request.send();
      final respStr = await response.stream.bytesToString();
      final decoded = jsonDecode(respStr);

      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        _alasanIzinController.clear();
        setState(() {
          _fileSurat = null;
          _tanggalIzinDipilih = null;
        });
        await widget.onRefreshData();
        if (mounted) {
          showAutoCloseSuccessPopup(
            context,
            decoded['message'] ?? 'Pengajuan izin berhasil dikirim!',
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(decoded['message'] ?? 'Gagal mengirim pengajuan izin'),
            backgroundColor: Colors.red,
          ),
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

  Future<void> _showEditPengajuanDialog(Map<dynamic, dynamic> item) async {
    final idPengajuan = item['id_Pengajuan_Izin'] ?? item['id_Izin'];
    final jenisAwal = (item['jenis_Izin'] ?? 'Izin').toString();
    final isPresensiApproval = jenisAwal.toLowerCase() == 'terlambat' ||
        jenisAwal.toLowerCase() == 'pulang_cepat' ||
        jenisAwal.toLowerCase() == 'pulang cepat';

    String selectedJenis = (jenisAwal == 'Sakit') ? 'Sakit' : 'Izin';
    final editAlasanCtrl =
        TextEditingController(text: (item['alasan'] ?? '').toString());
    XFile? fileSuratBaru;
    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setEditState) {
          return AlertDialog(
            title: Row(
              children: [
                AppIcon('clipboard-pen', color: context.fg(Colors.indigo)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPresensiApproval
                        ? 'Edit Alasan ${jenisAwal.replaceAll('_', ' ').toUpperCase()}'
                        : 'Edit Pengajuan Izin',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.tint(Colors.amber.shade50),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.shade300),
                    ),
                    child: Text(
                      'Pastikan surat yang dilampirkan terlihat jelas dan dapat dibaca, apabila surat kurang sesuai akan terjadi penolakan oleh Admin dan Anda harus mengunggah ulang surat yang sah.',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.fg(Colors.black87),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!isPresensiApproval) ...[
                    DropdownButtonFormField<String>(
                      initialValue: selectedJenis,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Pengajuan',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Izin', child: Text('Izin')),
                        DropdownMenuItem(value: 'Sakit', child: Text('Sakit')),
                      ],
                      onChanged: (val) =>
                          setEditState(() => selectedJenis = val!),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: editAlasanCtrl,
                    minLines: 2,
                    maxLines: 3,
                    style: const TextStyle(fontSize: 13.5),
                    decoration: InputDecoration(
                      labelText: 'Perbarui Alasan Lengkap',
                      labelStyle: const TextStyle(fontSize: 13),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  if (!isPresensiApproval) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await ImagePicker()
                            .pickImage(source: ImageSource.gallery);
                        if (picked != null) {
                          setEditState(() => fileSuratBaru = picked);
                        }
                      },
                      icon: const AppIcon('upload'),
                      label: Text(
                        fileSuratBaru == null
                            ? 'Ganti Foto Bukti Surat (Opsional)'
                            : 'File Baru: ${fileSuratBaru!.name}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        if (editAlasanCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Alasan tidak boleh kosong!'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        setEditState(() => isSaving = true);
                        try {
                          var request = http.MultipartRequest(
                            'PUT',
                            Uri.parse(
                              '${ApiService.baseUrl}/izin/edit/$idPengajuan',
                            ),
                          );

                          request.fields['jenis_Izin'] =
                              isPresensiApproval ? jenisAwal : selectedJenis;
                          request.fields['alasan'] =
                              editAlasanCtrl.text.trim();

                          if (fileSuratBaru != null) {
                            final bytes = await fileSuratBaru!.readAsBytes();
                            request.files.add(
                              http.MultipartFile.fromBytes(
                                'bukti_Surat',
                                bytes,
                                filename: fileSuratBaru!.name,
                              ),
                            );
                          }

                          final streamedRes = await request.send();
                          final respStr =
                              await streamedRes.stream.bytesToString();
                          final decoded = jsonDecode(respStr);

                          if (ctx.mounted) Navigator.pop(ctx);
                          await widget.onRefreshData();
                          if (mounted) {
                            final pesan = decoded['message'] ??
                                'Pengajuan berhasil diperbarui!';
                            if (streamedRes.statusCode == 200) {
                              showAutoCloseSuccessPopup(context, pesan);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(pesan),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        } finally {
                          if (ctx.mounted) setEditState(() => isSaving = false);
                        }
                      },
                icon: const AppIcon('send', size: 16),
                label: Text(isSaving ? 'Menyimpan...' : 'Simpan & Ajukan Ulang'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSubTabFormIzin(
    Color cardBg,
    Color cardBorder,
    Color textTitle,
    List<Map<String, String>> opsiTanggalIzin,
    String? tanggalIzinValid,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFCD900).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8630A).withValues(alpha: 0.3)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon.duotone(
                SolarIconsBoldDuotone.infoCircle,
                color: Color(0xFFE8630A),
                size: 18,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pastikan surat keterangan yang dilampirkan terlihat jelas dan dapat dibaca. Apabila kurang sesuai, Admin dapat menolak pengajuan.',
                  style: TextStyle(color: Color(0xFF001E6C), fontSize: 11, height: 1.35),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tanggal Izin / Sakit',
                style: TextStyle(color: textTitle, fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              if (opsiTanggalIzin.isEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Hari ini libur akhir pekan dan tidak ada tanggal Alpha yang dapat disusulkan.',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  key: ValueKey('tgl_izin_${tanggalIzinValid}_${opsiTanggalIzin.length}'),
                  initialValue: tanggalIzinValid,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: const AppIcon.duotone(
                        SolarIconsBoldDuotone.calendar,
                        size: 18,
                        color: Color(0xFFE8630A),
                      ),
                    ),
                  ),
                  items: opsiTanggalIzin.map((o) {
                    final bool alpha = o['label']!.contains('Alpha');
                    return DropdownMenuItem<String>(
                      value: o['tanggal'],
                      child: Text(
                        o['label']!,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: alpha ? FontWeight.bold : FontWeight.w600,
                          color: alpha ? const Color(0xFFDC2626) : textTitle,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _tanggalIzinDipilih = val);
                  },
                ),

              const SizedBox(height: 14),

              Text(
                'Jenis Pengajuan',
                style: TextStyle(color: textTitle, fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _jenisIzin = 'Izin'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(
                          color: _jenisIzin == 'Izin'
                              ? const Color(0xFF001E6C).withValues(alpha: 0.10)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _jenisIzin == 'Izin' ? const Color(0xFF001E6C) : cardBorder,
                            width: _jenisIzin == 'Izin' ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            AppIcon.duotone(
                              SolarIconsBoldDuotone.documentText,
                              color: _jenisIzin == 'Izin' ? context.fg(const Color(0xFF001E6C)) : const Color(0xFF64748B),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Izin',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _jenisIzin == 'Izin' ? const Color(0xFF001E6C) : const Color(0xFF64748B),
                                  ),
                                ),
                                const Text('Keperluan resmi', style: TextStyle(fontSize: 9.5, color: Color(0xFF64748B))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _jenisIzin = 'Sakit'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(
                          color: _jenisIzin == 'Sakit'
                              ? const Color(0xFFE8630A).withValues(alpha: 0.10)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _jenisIzin == 'Sakit' ? const Color(0xFFE8630A) : cardBorder,
                            width: _jenisIzin == 'Sakit' ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            AppIcon.duotone(
                              SolarIconsBoldDuotone.health,
                              color: _jenisIzin == 'Sakit' ? const Color(0xFFE8630A) : const Color(0xFF64748B),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sakit',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _jenisIzin == 'Sakit' ? const Color(0xFFE8630A) : const Color(0xFF64748B),
                                  ),
                                ),
                                const Text('Kondisi medis', style: TextStyle(fontSize: 9.5, color: Color(0xFF64748B))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Text(
                'Alasan Lengkap',
                style: TextStyle(color: textTitle, fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _alasanIzinController,
                maxLines: 3,
                style: TextStyle(color: textTitle, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Tuliskan alasan izin / sakit secara rinci...',
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),

              const SizedBox(height: 14),

              Text(
                'Unggah Bukti Surat / Dokumen Pendukung',
                style: TextStyle(color: textTitle, fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () async {
                  final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
                  if (picked != null) setState(() => _fileSurat = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF035397).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF035397).withValues(alpha: 0.3), style: BorderStyle.solid),
                  ),
                  child: Row(
                    children: [
                      const AppIcon.duotone(
                        SolarIconsBoldDuotone.upload,
                        color: Color(0xFFE8630A),
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _fileSurat == null ? 'Pilih foto atau dokumen bukti surat' : 'Terpilih: ${_fileSurat!.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: _fileSurat != null ? FontWeight.bold : FontWeight.normal,
                            color: _fileSurat != null ? const Color(0xFF001E6C) : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                      if (_fileSurat != null)
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const AppIcon.duotone(
                            SolarIconsBoldDuotone.closeCircle,
                            size: 16,
                            color: Colors.red,
                          ),
                          onPressed: () => setState(() => _fileSurat = null),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF001E6C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: _isLoading ? null : _submitPengajuanIzin,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcon.duotone(
                            SolarIconsBoldDuotone.plain2,
                            size: 16,
                            color: Color(0xFFFCD900),
                          ),
                          SizedBox(width: 8),
                          Text('KIRIM PENGAJUAN IZIN', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubTabStatusIzin(
    Color cardBg,
    Color cardBorder,
    Color textTitle,
    List<Map<dynamic, dynamic>> semuaIzin,
    List<Map<dynamic, dynamic>> izinTerfilter,
  ) {
    int hitungStatus(String st) =>
        semuaIzin.where((it) => (it['status_Approval'] ?? 'Menunggu').toString() == st).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('Semua', 'Semua', semuaIzin.length),
              const SizedBox(width: 6),
              _buildFilterChip('Menunggu', 'Menunggu', hitungStatus('Menunggu')),
              const SizedBox(width: 6),
              _buildFilterChip('Disetujui', 'Disetujui', hitungStatus('Disetujui')),
              const SizedBox(width: 6),
              _buildFilterChip('Ditolak', 'Ditolak', hitungStatus('Ditolak')),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (izinTerfilter.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: Text(
                _filterStatusIzinKar == 'Semua'
                    ? 'Belum ada riwayat pengajuan izin.'
                    : 'Tidak ada pengajuan berstatus "$_filterStatusIzinKar".',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: izinTerfilter.length,
            itemBuilder: (ctx, idx) {
              final item = izinTerfilter[idx];
              final status = (item['status_Approval'] ?? 'Menunggu').toString();
              final jenis = (item['jenis_Izin'] ?? 'Izin').toString();
              final bool bisaEdit = status != 'Disetujui';

              Color statusColor;
              Color statusBg;
              if (status == 'Disetujui') {
                statusColor = const Color(0xFF16A34A);
                statusBg = const Color(0xFFDCFCE7);
              } else if (status == 'Ditolak') {
                statusColor = const Color(0xFFDC2626);
                statusBg = const Color(0xFFFEE2E2);
              } else {
                statusColor = const Color(0xFFD97706);
                statusBg = const Color(0xFFFEF3C7);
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
                          '$jenis • ${formatTanggal(item['tanggal_Pengajuan'])}',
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
                            style: TextStyle(color: statusColor, fontSize: 10.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Alasan: ${item['alasan'] ?? '-'}',
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
                    ),
                    BuktiSuratViewer(item: item),
                    if (bisaEdit) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => _showEditPengajuanDialog(item),
                          icon: const AppIcon.duotone(
                            SolarIconsBoldDuotone.pen2,
                            size: 14,
                            color: Color(0xFFE8630A),
                          ),
                          label: const Text('Edit / Ajukan Ulang', style: TextStyle(fontSize: 11, color: Color(0xFF035397), fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value, int count) {
    final bool isSelected = _filterStatusIzinKar == value;
    return GestureDetector(
      onTap: () => setState(() => _filterStatusIzinKar = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF001E6C) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF001E6C) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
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

    final opsiTanggalIzin = _getOpsiTanggalPengajuanIzin();
    final tanggalIzinValid = _tanggalIzinTerpilihValid(opsiTanggalIzin);

    final List<Map<dynamic, dynamic>> semuaIzin = widget.izinList
        .map((e) => Map<dynamic, dynamic>.from(e as Map))
        .toList();

    String statusDari(Map<dynamic, dynamic> it) =>
        (it['status_Approval'] ?? 'Menunggu').toString();

    final List<Map<dynamic, dynamic>> izinTerfilter = _filterStatusIzinKar == 'Semua'
        ? semuaIzin
        : semuaIzin.where((it) => statusDari(it) == _filterStatusIzinKar).toList();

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
                        'Pengajuan Izin',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCD900),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Batas H+2',
                          style: TextStyle(color: Color(0xFF001E6C), fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Izin / Sakit Hari Kerja & Susulan Alpha',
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
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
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
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _subTabIzin = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _subTabIzin == 0 ? const Color(0xFF001E6C) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AppIcon.duotone(
                                  SolarIconsBoldDuotone.documentAdd,
                                  size: 16,
                                  color: _subTabIzin == 0 ? const Color(0xFFFCD900) : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Buat Pengajuan',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: _subTabIzin == 0 ? Colors.white : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _subTabIzin = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _subTabIzin == 1 ? const Color(0xFF001E6C) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AppIcon.duotone(
                                  SolarIconsBoldDuotone.clipboardCheck,
                                  size: 16,
                                  color: _subTabIzin == 1 ? const Color(0xFFFCD900) : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Status & Approval',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: _subTabIzin == 1 ? Colors.white : const Color(0xFF64748B),
                                  ),
                                ),
                                if (semuaIzin.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE8630A),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${semuaIzin.length}',
                                      style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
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
                child: _subTabIzin == 0
                    ? _buildSubTabFormIzin(cardBg, cardBorder, textTitle, opsiTanggalIzin, tanggalIzinValid)
                    : _buildSubTabStatusIzin(cardBg, cardBorder, textTitle, semuaIzin, izinTerfilter),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
