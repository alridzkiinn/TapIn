import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/input_formatters.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/success_toast.dart';
import '../admin_helpers.dart';

class KelolaAkunTab extends StatefulWidget {
  final Map<String, dynamic> adminData;
  final List<dynamic> karyawanList;
  final String waktuRealTime;
  final Future<void> Function() onRefresh;
  final VoidCallback onLogout;

  const KelolaAkunTab({
    super.key,
    required this.adminData,
    required this.karyawanList,
    required this.waktuRealTime,
    required this.onRefresh,
    required this.onLogout,
  });

  @override
  State<KelolaAkunTab> createState() => KelolaAkunTabState();
}

class KelolaAkunTabState extends State<KelolaAkunTab> {
  final TextEditingController _searchKaryawanCtrl = TextEditingController();
  final TextEditingController _idMinCtrl = TextEditingController();
  final TextEditingController _idMaxCtrl = TextEditingController();
  String _filterJabatan = 'Semua';
  String _filterJenisKelamin = 'Semua';
  bool _filterLanjutanTerbuka = false;

  @override
  void dispose() {
    _searchKaryawanCtrl.dispose();
    _idMinCtrl.dispose();
    _idMaxCtrl.dispose();
    super.dispose();
  }

  List<dynamic> get _karyawanList => widget.karyawanList;
  Future<void> _refreshAll() => widget.onRefresh();
  Future<void> _showAutoCloseSuccessPopup(String pesan) =>
      showAutoCloseSuccessPopup(context, pesan);
  String? _getFotoUrl(dynamic raw) => getFotoUrl(raw);
  String _inisialNama(String raw) => inisialNama(raw);
  void _showLogoutSheet(BuildContext context) => widget.onLogout();

  Future<void> showFormDialog({dynamic item}) =>
      _showFormKaryawanDialog(item: item);

  List<dynamic> get _filteredKaryawanList {
    final query = _searchKaryawanCtrl.text.trim().toLowerCase();
    final int? minId = int.tryParse(_idMinCtrl.text.trim());
    final int? maxId = int.tryParse(_idMaxCtrl.text.trim());

    final hasil = _karyawanList.where((raw) {
      final k = raw as Map;
      final int id = int.tryParse(k['id_Karyawan'].toString()) ?? 0;
      final String nama = (k['nama'] ?? '').toString().toLowerCase();
      final String jabatan = (k['jabatan'] ?? 'FP').toString();
      final String jk = (k['jenis_Kelamin'] ?? 'Pria').toString();

      if (query.isNotEmpty) {
        final cleanQuery = query.replaceAll('#', '');
        final cocokNama = nama.contains(query);
        final cocokId = id.toString().contains(cleanQuery);
        final cocokEmail = (k['email'] ?? '').toString().toLowerCase().contains(
          query,
        );
        if (!cocokNama && !cocokId && !cocokEmail) return false;
      }

      if (minId != null && id < minId) return false;
      if (maxId != null && id > maxId) return false;
      if (_filterJabatan != 'Semua' && jabatan != _filterJabatan) return false;
      if (_filterJenisKelamin != 'Semua' && jk != _filterJenisKelamin) {
        return false;
      }

      return true;
    }).toList();

    hasil.sort((a, b) {
      final idA = int.tryParse(a['id_Karyawan'].toString()) ?? 0;
      final idB = int.tryParse(b['id_Karyawan'].toString()) ?? 0;
      return idA.compareTo(idB);
    });

    return hasil;
  }

  void _resetFilterKaryawan() {
    setState(() {
      _searchKaryawanCtrl.clear();
      _idMinCtrl.clear();
      _idMaxCtrl.clear();
      _filterJabatan = 'Semua';
      _filterJenisKelamin = 'Semua';
    });
  }

  Future<void> _resetBiometrikWajahKaryawan(int id, String nama) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            AppIcon('shield-off', color: context.fg(Colors.orange)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Reset Biometrik Wajah?',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin mereset data biometrik wajah milik "$nama" (ID: #$id)?\n\n'
          'Setelah di-reset, foto dan vektor wajah lama akan dihapus sehingga "$nama" dapat mendaftarkan ulang biometrik wajahnya (1 kali) di menu Kelola Profil.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade800,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const AppIcon('rotate-ccw', size: 18),
            label: const Text('Ya, Reset Biometrik'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final res = await http.put(
        Uri.parse('${ApiService.baseUrl}/admin/karyawan/$id/reset-wajah'),
        headers: {'Content-Type': 'application/json'},
      );
      final decoded = jsonDecode(res.body);

      await _refreshAll();

      if (!mounted) return;
      if (res.statusCode == 200) {
        _showAutoCloseSuccessPopup(
          decoded['message'] ?? 'Biometrik wajah berhasil di-reset!',
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              decoded['message'] ?? 'Gagal mereset biometrik wajah!',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reset wajah: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showFormKaryawanDialog({dynamic item}) async {
    final isEdit = item != null;
    final namaCtrl = TextEditingController(text: isEdit ? item['nama'] : '');
    final emailCtrl = TextEditingController(text: isEdit ? item['email'] : '');
    final passCtrl = TextEditingController();
    final tlpCtrl = TextEditingController(
      text: isEdit ? item['no_Tlp'] : '+62',
    );
    String jenisKelamin = isEdit ? (item['jenis_Kelamin'] ?? 'Pria') : 'Pria';
    if (jenisKelamin != 'Pria' && jenisKelamin != 'Wanita') {
      jenisKelamin = 'Pria';
    }

    const daftarJabatan = ['FP', 'Asman', 'MM', 'CMM', 'BDM'];
    String jabatan = isEdit ? (item['jabatan'] ?? 'FP').toString() : 'FP';
    if (!daftarJabatan.contains(jabatan)) {
      jabatan = 'FP';
    }

    final fotoUrl = isEdit
        ? _getFotoUrl(
            item['foto_wajah'] ??
                item['foto_Wajah'] ??
                item['data_wajah'] ??
                item['data_Wajah'],
          )
        : null;
    final rawDataWajah = isEdit
        ? (item['data_wajah'] ?? item['data_Wajah'])
        : null;
    final sudahAdaBiometrik =
        isEdit &&
        rawDataWajah != null &&
        rawDataWajah.toString().trim().isNotEmpty &&
        rawDataWajah.toString().trim().toLowerCase() != 'null';

    String? errNama;
    String? errEmail;
    String? errPass;
    String? errTlp;
    int shakeKey = 0;
    bool sembunyikanPassword = true;

    Widget buildShakeWrapper({required int trigger, required Widget child}) {
      return TweenAnimationBuilder<double>(
        key: ValueKey('shake_$trigger'),
        tween: Tween<double>(begin: 0.0, end: trigger > 0 ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 450),
        builder: (context, value, childWidget) {
          final double offset = trigger == 0
              ? 0.0
              : (1.0 - value) * 10.0 * math.sin(value * 18.85);
          return Transform.translate(
            offset: Offset(offset, 0),
            child: childWidget,
          );
        },
        child: child,
      );
    }

    String? cekValidasiNama(String teks) {
      final v = teks.trim();
      if (v.isEmpty) {
        return 'Nama tidak boleh kosong!';
      }
      if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) {
        return 'Nama hanya boleh berisi huruf, angka tidak diperbolehkan!';
      }
      if (v.length > 50) {
        return 'Nama ditolak! Maksimal 50 karakter (saat ini: ${v.length}).';
      }
      return null;
    }

    String? cekValidasiEmail(String teks) {
      final v = teks.trim();
      if (v.isEmpty) {
        return 'Email tidak boleh kosong!';
      }
      if (v.length > 100) {
        return 'Email ditolak! Maksimal 100 karakter.';
      }

      final formatEmailValid = RegExp(
        r'^[a-zA-Z0-9]+([._%+-][a-zA-Z0-9]+)*@[a-zA-Z0-9]+([.-][a-zA-Z0-9]+)*\.com$',
        caseSensitive: false,
      );
      if (!formatEmailValid.hasMatch(v)) {
        return 'Email tidak valid! masukkan email yang benar';
      }

      final idSedangDiedit = isEdit ? item['id_Karyawan'].toString() : '';
      final sudahDipakai = _karyawanList.any((raw) {
        final k = raw as Map;
        final idLain = (k['id_Karyawan'] ?? '').toString();
        final emailLain = (k['email'] ?? '').toString().trim().toLowerCase();
        return idLain != idSedangDiedit && emailLain == v.toLowerCase();
      });
      if (sudahDipakai) {
        return 'Email sudah digunakan oleh akun karyawan lain!';
      }

      return null;
    }

    String? cekValidasiPassword(String teks) {
      final v = teks.trim();
      if (!isEdit && v.isEmpty) {
        return 'Password tidak boleh kosong!';
      }
      if (v.length > 255) {
        return 'Password ditolak! Maksimal 255 karakter.';
      }
      return null;
    }

    String? cekValidasiTelepon(String teks) {
      final v = teks.trim();

      if (v.isEmpty || v == '+62') {
        return 'No. Telepon tidak boleh kosong!';
      }

      if (!v.startsWith('+628')) {
        return 'Nomor telepon harus diawali 8 setelah +62.';
      }

      final afterPrefix = v.substring(3);
      if (afterPrefix.length < 9) {
        return 'No. Telepon belum lengkap (minimal 9 digit setelah +62).';
      }

      final idSedangDiedit = isEdit ? item['id_Karyawan'].toString() : '';
      Map? pemilikNomor;
      for (final raw in _karyawanList) {
        final k = raw as Map;
        final idLain = (k['id_Karyawan'] ?? '').toString();
        final tlpLain = (k['no_Tlp'] ?? '').toString().trim();
        if (idLain != idSedangDiedit && tlpLain.isNotEmpty && tlpLain == v) {
          pemilikNomor = k;
          break;
        }
      }

      if (pemilikNomor != null) {
        return 'No. Telepon sudah digunakan oleh ${pemilikNomor['nama']} (ID: #${pemilikNomor['id_Karyawan']})!';
      }

      return null;
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          bool validasiInputForm() {
            final eNama = cekValidasiNama(namaCtrl.text);
            final eEmail = cekValidasiEmail(emailCtrl.text);
            final ePass = cekValidasiPassword(passCtrl.text);
            final eTlp = cekValidasiTelepon(tlpCtrl.text);

            final String? firstError = eNama ?? eEmail ?? ePass ?? eTlp;

            setDialogState(() {
              errNama = eNama;
              errEmail = eEmail;
              errPass = ePass;
              errTlp = eTlp;
              if (firstError != null) {
                shakeKey++;
              }
            });

            return firstError == null;
          }

          return AlertDialog(
            title: Text(
              isEdit
                  ? 'Edit Akun Karyawan (ID: #${item['id_Karyawan']})'
                  : 'Tambah Akun Karyawan',
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: buildShakeWrapper(
                  trigger: shakeKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isEdit) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: sudahAdaBiometrik
                                ? context.tint(Colors.green.shade50)
                                : context.tint(Colors.grey.shade100),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: sudahAdaBiometrik
                                  ? Colors.green.shade300
                                  : context.tint(Colors.grey.shade300),
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 95,
                                height: 95,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: sudahAdaBiometrik
                                        ? Colors.green.shade700
                                        : Colors.grey,
                                    width: 2.5,
                                  ),
                                  color: context.appSurface,
                                ),
                                child: ClipOval(
                                  child: fotoUrl != null
                                      ? Image.network(
                                          fotoUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              const AppIcon(
                                                'user',
                                                size: 50,
                                                color: Colors.grey,
                                              ),
                                        )
                                      : const AppIcon(
                                          'shield-off',
                                          size: 46,
                                          color: Colors.grey,
                                        ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                sudahAdaBiometrik
                                    ? '✓ Biometrik Wajah Terdaftar (Terkunci)'
                                    : 'Belum Mendaftarkan Biometrik Wajah',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: sudahAdaBiometrik
                                      ? context.fg(Colors.green.shade800)
                                      : context.fg(Colors.black54),
                                ),
                              ),
                              if (sudahAdaBiometrik) ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.orange.shade900,
                                      side: BorderSide(
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                    onPressed: () async {
                                      Navigator.pop(ctx);
                                      await _resetBiometrikWajahKaryawan(
                                        int.parse(
                                          item['id_Karyawan'].toString(),
                                        ),
                                        item['nama'].toString(),
                                      );
                                    },
                                    icon: const AppIcon('rotate-ccw', size: 18),
                                    label: const Text(
                                      'Reset Biometrik Wajah Karyawan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      TextField(
                        controller: namaCtrl,
                        onChanged: (v) {
                          setDialogState(() {
                            errNama = cekValidasiNama(v);
                          });
                        },
                        decoration: InputDecoration(
                          labelText: 'Nama Lengkap',
                          errorText: errNama,
                          errorMaxLines: 2,
                          suffixIcon: errNama != null
                              ? AppIcon(
                                  'alert-circle',
                                  color: context.fg(Colors.red.shade700),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: jenisKelamin,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Kelamin',
                        ),
                        items: const ['Pria', 'Wanita']
                            .map(
                              (jk) =>
                                  DropdownMenuItem(value: jk, child: Text(jk)),
                            )
                            .toList(),
                        onChanged: (v) => jenisKelamin = v!,
                      ),
                      const SizedBox(height: 8),

                      TextField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (v) {
                          setDialogState(() {
                            errEmail = cekValidasiEmail(v);
                          });
                        },
                        decoration: InputDecoration(
                          labelText: 'Email',
                          errorText: errEmail,
                          errorMaxLines: 2,
                          suffixIcon: errEmail != null
                              ? AppIcon(
                                  'alert-circle',
                                  color: context.fg(Colors.red.shade700),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),

                      TextField(
                        controller: passCtrl,
                        obscureText: sembunyikanPassword,
                        onChanged: (v) {
                          setDialogState(() {
                            errPass = cekValidasiPassword(v);
                          });
                        },
                        decoration: InputDecoration(
                          labelText: isEdit
                              ? 'Password Baru (Kosongkan jika tetap)'
                              : 'Password',
                          errorText: errPass,
                          errorMaxLines: 2,
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (errPass != null)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: AppIcon(
                                    'alert-circle',
                                    color: context.fg(Colors.red.shade700),
                                  ),
                                ),
                              IconButton(
                                tooltip: sembunyikanPassword
                                    ? 'Lihat Password'
                                    : 'Sembunyikan Password',
                                icon: AppIcon(
                                  sembunyikanPassword ? 'eye-off' : 'eye',
                                  size: 20,
                                ),
                                onPressed: () {
                                  setDialogState(() {
                                    sembunyikanPassword = !sembunyikanPassword;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      TextField(
                        controller: tlpCtrl,
                        keyboardType: TextInputType.phone,
                        inputFormatters: const [IndoPhoneInputFormatter()],
                        onChanged: (v) {
                          if (errTlp != null) {
                            setDialogState(() {
                              errTlp = null;
                            });
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'No. Telepon',
                          errorText: errTlp,
                          errorMaxLines: 2,
                        ),
                      ),
                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: jabatan,
                        decoration: const InputDecoration(labelText: 'Jabatan'),
                        items: const ['FP', 'Asman', 'MM', 'CMM', 'BDM']
                            .map(
                              (j) => DropdownMenuItem(value: j, child: Text(j)),
                            )
                            .toList(),
                        onChanged: (v) => jabatan = v!,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!validasiInputForm()) {
                    return;
                  }

                  final url = isEdit
                      ? '${ApiService.baseUrl}/admin/karyawan/${item['id_Karyawan']}'
                      : '${ApiService.baseUrl}/admin/karyawan';
                  final body = jsonEncode({
                    'id_Admin': widget.adminData['id_Admin'],
                    'nama': namaCtrl.text.trim(),
                    'jenis_Kelamin': jenisKelamin,
                    'email': emailCtrl.text.trim(),
                    'password': passCtrl.text.trim(),
                    'no_Tlp': tlpCtrl.text.trim(),
                    'jabatan': jabatan,
                  });

                  final res = isEdit
                      ? await http.put(
                          Uri.parse(url),
                          headers: {'Content-Type': 'application/json'},
                          body: body,
                        )
                      : await http.post(
                          Uri.parse(url),
                          headers: {'Content-Type': 'application/json'},
                          body: body,
                        );

                  final decoded = jsonDecode(res.body);
                  if (res.statusCode != 200 && res.statusCode != 201) {
                    final msg = decoded['message'] ?? 'Gagal menyimpan data karyawan!';
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text(msg),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                    return;
                  }

                  if (ctx.mounted) Navigator.pop(ctx);
                  _refreshAll();
                  if (mounted) {
                    _showAutoCloseSuccessPopup(
                      decoded['message'] ??
                          (isEdit
                              ? 'Data karyawan berhasil diperbarui!'
                              : 'Akun karyawan berhasil dibuat!'),
                    );
                  }
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _hapusKaryawan(int id, String nama) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Akun Karyawan'),
        content: Text(
          'Apakah Anda yakin ingin menghapus akun "$nama" (ID: #$id)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final res = await http.delete(
          Uri.parse('${ApiService.baseUrl}/admin/karyawan/$id'),
        );
        final decoded = jsonDecode(res.body);

        await _refreshAll();

        if (!mounted) return;
        if (res.statusCode == 200) {
          _showAutoCloseSuccessPopup(
            decoded['message'] ?? 'Data karyawan berhasil dihapus!',
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                decoded['message'] ?? 'Gagal menghapus data karyawan',
              ),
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
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredKaryawanList;
    final totalAkun = _karyawanList.length;
    final adaFilterAktif =
        _searchKaryawanCtrl.text.isNotEmpty ||
        _idMinCtrl.text.isNotEmpty ||
        _idMaxCtrl.text.isNotEmpty ||
        _filterJabatan != 'Semua' ||
        _filterJenisKelamin != 'Semua';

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
                                  'Kelola Akun Karyawan',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Direktori akun, jabatan & biometrik wajah',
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
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  await _refreshAll();
                                  if (!mounted) return;
                                  messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Data berhasil disinkronkan!',
                                        ),
                                        duration: Duration(seconds: 2),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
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
                                  onTap: () => _showLogoutSheet(context),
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
                    padding: const EdgeInsets.all(14),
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
                          color: const Color(0xFF001E6C)
                              .withValues(alpha: 0.14),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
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
                            controller: _searchKaryawanCtrl,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.isDark
                                  ? Colors.white
                                  : const Color(0xFF001E6C),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari Nama atau ID Karyawan...',
                              hintStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.normal,
                                color: Color(0xFF94A3B8),
                              ),
                              prefixIcon: const Padding(
                                padding: EdgeInsets.all(12),
                                child: AppIcon(
                                  'search',
                                  size: 16,
                                  color: Color(0xFF035397),
                                ),
                              ),
                              suffixIcon: _searchKaryawanCtrl.text.isNotEmpty
                                  ? Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: InkWell(
                                        onTap: () {
                                          _searchKaryawanCtrl.clear();
                                          setState(() {});
                                        },
                                        borderRadius: BorderRadius.circular(20),
                                        child: Container(
                                          width: 20,
                                          height: 20,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFE2E8F0),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Center(
                                            child: AppIcon(
                                              'close',
                                              size: 12,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : null,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 12,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${filteredList.length} dari $totalAkun akun',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: context.isDark
                                        ? Colors.white
                                        : const Color(0xFF001E6C),
                                  ),
                                ),
                                if (adaFilterAktif) ...[
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: _resetFilterKaryawan,
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8630A)
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'Reset',
                                        style: TextStyle(
                                          color: Color(0xFFE8630A),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            InkWell(
                              onTap: () => setState(
                                () => _filterLanjutanTerbuka =
                                    !_filterLanjutanTerbuka,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              child: Row(
                                children: [
                                  const Text(
                                    'Filter lanjutan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF035397),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  AppIcon.duotone(
                                    _filterLanjutanTerbuka
                                        ? SolarIconsBoldDuotone.altArrowUp
                                        : SolarIconsBoldDuotone.altArrowDown,
                                    size: 16,
                                    color: const Color(0xFFE8630A),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          alignment: Alignment.topCenter,
                          child: _filterLanjutanTerbuka
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 12),
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFE2E8F0),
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
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: context.isDark
                                                    ? const Color(0xFF334155)
                                                    : const Color(0xFFE2E8F0),
                                              ),
                                            ),
                                            child: TextField(
                                              controller: _idMinCtrl,
                                              keyboardType:
                                                  TextInputType.number,
                                              onChanged: (_) => setState(() {}),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: context.isDark
                                                    ? Colors.white
                                                    : const Color(0xFF001E6C),
                                              ),
                                              decoration: const InputDecoration(
                                                hintText: 'ID Dari (Min)',
                                                hintStyle: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.normal,
                                                  color: Color(0xFF94A3B8),
                                                ),
                                                prefixIcon: Padding(
                                                  padding: EdgeInsets.all(10),
                                                  child: AppIcon(
                                                    'hash',
                                                    size: 14,
                                                    color: Color(0xFF035397),
                                                  ),
                                                ),
                                                isDense: true,
                                                contentPadding:
                                                    EdgeInsets.symmetric(
                                                      vertical: 8,
                                                      horizontal: 8,
                                                    ),
                                                border: InputBorder.none,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8.0,
                                          ),
                                          child: Text(
                                            's/d',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: context.isDark
                                                  ? const Color(0xFF0F172A)
                                                  : const Color(0xFFF8FAFC),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: context.isDark
                                                    ? const Color(0xFF334155)
                                                    : const Color(0xFFE2E8F0),
                                              ),
                                            ),
                                            child: TextField(
                                              controller: _idMaxCtrl,
                                              keyboardType:
                                                  TextInputType.number,
                                              onChanged: (_) => setState(() {}),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: context.isDark
                                                    ? Colors.white
                                                    : const Color(0xFF001E6C),
                                              ),
                                              decoration: const InputDecoration(
                                                hintText: 'ID Sampai (Max)',
                                                hintStyle: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.normal,
                                                  color: Color(0xFF94A3B8),
                                                ),
                                                prefixIcon: Padding(
                                                  padding: EdgeInsets.all(10),
                                                  child: AppIcon(
                                                    'hash',
                                                    size: 14,
                                                    color: Color(0xFF035397),
                                                  ),
                                                ),
                                                isDense: true,
                                                contentPadding:
                                                    EdgeInsets.symmetric(
                                                      vertical: 8,
                                                      horizontal: 8,
                                                    ),
                                                border: InputBorder.none,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    Row(
                                      children: [
                                        Expanded(
                                          child: DropdownButtonFormField<String>(
                                            isExpanded: true,
                                            key: ValueKey(
                                              'jabatan_$_filterJabatan',
                                            ),
                                            initialValue: _filterJabatan,
                                            isDense: true,
                                            decoration: InputDecoration(
                                              labelText: 'Filter Jabatan',
                                              labelStyle: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF035397),
                                              ),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                    horizontal: 10,
                                                  ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFFCBD5E1),
                                                ),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFFCBD5E1),
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFF035397),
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
                                                    ]
                                                    .map(
                                                      (j) => DropdownMenuItem(
                                                        value: j,
                                                        child: Text(
                                                          j,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color:
                                                                context.isDark
                                                                ? Colors.white
                                                                : const Color(
                                                                    0xFF001E6C,
                                                                  ),
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                            onChanged: (val) {
                                              if (val != null) {
                                                setState(
                                                  () => _filterJabatan = val,
                                                );
                                              }
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: DropdownButtonFormField<String>(
                                            isExpanded: true,
                                            key: ValueKey(
                                              'jk_$_filterJenisKelamin',
                                            ),
                                            initialValue: _filterJenisKelamin,
                                            isDense: true,
                                            decoration: InputDecoration(
                                              labelText: 'Jenis Kelamin',
                                              labelStyle: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF035397),
                                              ),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                    horizontal: 10,
                                                  ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFFCBD5E1),
                                                ),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFFCBD5E1),
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFF035397),
                                                  width: 1.5,
                                                ),
                                              ),
                                            ),
                                            items:
                                                const [
                                                      'Semua',
                                                      'Pria',
                                                      'Wanita',
                                                    ]
                                                    .map(
                                                      (jk) => DropdownMenuItem(
                                                        value: jk,
                                                        child: Text(
                                                          jk,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color:
                                                                context.isDark
                                                                ? Colors.white
                                                                : const Color(
                                                                    0xFF001E6C,
                                                                  ),
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                            onChanged: (val) {
                                              if (val != null) {
                                                setState(
                                                  () =>
                                                      _filterJenisKelamin = val,
                                                );
                                              }
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (filteredList.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 36,
                        horizontal: 20,
                      ),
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
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F6FC),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Center(
                              child: AppIcon(
                                'users',
                                size: 24,
                                color: Color(0xFF035397),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Akun Tidak Ditemukan',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: context.isDark
                                  ? Colors.white
                                  : const Color(0xFF001E6C),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ubah kata kunci atau rentang ID untuk melihat akun lainnya.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          if (adaFilterAktif) ...[
                            const SizedBox(height: 14),
                            ElevatedButton(
                              onPressed: _resetFilterKaryawan,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF001E6C),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                              ),
                              child: const Text(
                                'Reset Filter',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    ...filteredList.map((raw) {
                      final k = raw as Map;
                      final idKaryawan =
                          int.tryParse(k['id_Karyawan'].toString()) ?? 0;
                      final jk = (k['jenis_Kelamin'] ?? 'Pria').toString();
                      final jabatan = (k['jabatan'] ?? 'FP').toString();
                      final nama = (k['nama'] ?? '-').toString();
                      final email = (k['email'] ?? '-').toString();
                      final noTlp =
                          (k['no_Tlp'] ??
                                  k['no_Telepon'] ??
                                  k['no_telepon'] ??
                                  '-')
                              .toString();

                      final fotoUrl = _getFotoUrl(
                        k['foto_wajah'] ??
                            k['foto_Wajah'] ??
                            k['data_wajah'] ??
                            k['data_Wajah'],
                      );
                      final rawDataWajah = k['data_wajah'] ?? k['data_Wajah'];
                      final sudahAdaVektor =
                          rawDataWajah != null &&
                          rawDataWajah.toString().trim().isNotEmpty &&
                          rawDataWajah.toString().trim().toLowerCase() !=
                              'null';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF035397)
                                          .withValues(alpha: 0.15),
                                      width: 2,
                                    ),
                                    color: jk == 'Wanita'
                                        ? const Color(0xFF035397)
                                        : const Color(0xFF001E6C),
                                  ),
                                  child: ClipOval(
                                    child: fotoUrl != null
                                        ? Image.network(
                                            fotoUrl,
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => Center(
                                              child: Text(
                                                _inisialNama(nama),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          )
                                        : Center(
                                            child: Text(
                                              _inisialNama(nama),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                              ),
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
                                      Wrap(
                                        spacing: 5,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF001E6C),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'ID: #$idKaryawan',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: jk == 'Wanita'
                                                  ? const Color(0xFFFDF2F8)
                                                  : const Color(0xFFF0F9FF),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: jk == 'Wanita'
                                                    ? const Color(0xFFFBCFE8)
                                                    : const Color(
                                                        0xFFBAE6FD,
                                                      ).withValues(alpha: 0.8),
                                              ),
                                            ),
                                            child: Text(
                                              jk,
                                              style: TextStyle(
                                                color: jk == 'Wanita'
                                                    ? const Color(0xFFBE185D)
                                                    : const Color(0xFF0369A1),
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF0F6FC),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: const Color(0xFF035397)
                                                    .withValues(alpha: 0.2),
                                              ),
                                            ),
                                            child: Text(
                                              jabatan,
                                              style: const TextStyle(
                                                color: Color(0xFF035397),
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        nama,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: context.isDark
                                              ? Colors.white
                                              : const Color(0xFF001E6C),
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 8),

                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: sudahAdaVektor
                                          ? () => _resetBiometrikWajahKaryawan(
                                              idKaryawan,
                                              nama,
                                            )
                                          : null,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: sudahAdaVektor
                                              ? const Color(0xFFFFFBEB)
                                              : (context.isDark
                                                    ? const Color(0xFF0F172A)
                                                    : const Color(0xFFF1F5F9)),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: sudahAdaVektor
                                                ? const Color(0xFFFDE68A)
                                                : (context.isDark
                                                      ? const Color(0xFF334155)
                                                      : const Color(
                                                          0xFFE2E8F0,
                                                        )),
                                          ),
                                        ),
                                        child: Center(
                                          child: AppIcon(
                                            'shield-off',
                                            size: 14,
                                            color: sudahAdaVektor
                                                ? const Color(0xFFB45309)
                                                : const Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),

                                    InkWell(
                                      onTap: () =>
                                          _showFormKaryawanDialog(item: k),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF0F6FC),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF035397)
                                                .withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: const Center(
                                          child: AppIcon(
                                            'edit',
                                            size: 14,
                                            color: Color(0xFF035397),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),

                                    InkWell(
                                      onTap: () =>
                                          _hapusKaryawan(idKaryawan, nama),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFEF2F2),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFFECACA),
                                          ),
                                        ),
                                        child: const Center(
                                          child: AppIcon(
                                            'trash-2',
                                            size: 14,
                                            color: Color(0xFFDC2626),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: context.isDark
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: context.isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFE2E8F0)
                                            .withValues(alpha: 0.8),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: const [
                                          AppIcon(
                                            'mail',
                                            size: 13,
                                            color: Color(0xFF035397),
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Email',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          email,
                                          textAlign: TextAlign.end,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: context.isDark
                                                ? Colors.white
                                                : const Color(0xFF001E6C),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),

                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: const [
                                          AppIcon(
                                            'phone',
                                            size: 13,
                                            color: Color(0xFF035397),
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Telp',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          noTlp,
                                          textAlign: TextAlign.end,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: context.isDark
                                                ? Colors.white
                                                : const Color(0xFF001E6C),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),

                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFE2E8F0),
                                  ),
                                  const SizedBox(height: 6),

                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: const [
                                          AppIcon(
                                            'scan-face',
                                            size: 13,
                                            color: Color(0xFF035397),
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Biometrik Wajah',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (sudahAdaVektor)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFECFDF5),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFA7F3D0),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: const [
                                              AppIcon(
                                                'check-circle',
                                                size: 11,
                                                color: Color(0xFF047857),
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'Terdaftar ✓',
                                                style: TextStyle(
                                                  color: Color(0xFF047857),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF5EE),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFE8630A)
                                                  .withValues(alpha: 0.3),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: const [
                                              AppIcon(
                                                'alert-circle',
                                                size: 11,
                                                color: Color(0xFFE8630A),
                                              ),
                                              SizedBox(width: 4),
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
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

}
