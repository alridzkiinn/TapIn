import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/input_formatters.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/success_toast.dart';
import 'ubah_password_dialog.dart';

Future<void> showKelolaProfilDialog(
  BuildContext context, {
  required Map<String, dynamic> profilKaryawan,
  required ValueChanged<Map<String, dynamic>> onProfilUpdated,
  VoidCallback? onBukaBiometrik,
}) {
  return showDialog(
    context: context,
    builder: (ctx) => KelolaProfilDialog(
      profilKaryawan: profilKaryawan,
      onProfilUpdated: onProfilUpdated,
      onBukaBiometrik: onBukaBiometrik,
    ),
  );
}

class KelolaProfilDialog extends StatefulWidget {
  final Map<String, dynamic> profilKaryawan;
  final ValueChanged<Map<String, dynamic>> onProfilUpdated;
  final VoidCallback? onBukaBiometrik;

  const KelolaProfilDialog({
    super.key,
    required this.profilKaryawan,
    required this.onProfilUpdated,
    this.onBukaBiometrik,
  });

  @override
  State<KelolaProfilDialog> createState() => _KelolaProfilDialogState();
}

class _KelolaProfilDialogState extends State<KelolaProfilDialog> {
  late Map<String, dynamic> _localProfil;

  @override
  void initState() {
    super.initState();
    _localProfil = Map<String, dynamic>.from(widget.profilKaryawan);
  }

  void _handleProfilUpdated(Map<String, dynamic> updated) {
    setState(() {
      _localProfil = Map<String, dynamic>.from(updated);
    });
    widget.onProfilUpdated(updated);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textTitle = isDark ? Colors.white : const Color(0xFF001E6C);

    final bool sudahBiometrik = (_localProfil['data_wajah'] != null &&
            _localProfil['data_wajah'].toString().trim().isNotEmpty) ||
        (_localProfil['foto_wajah'] != null &&
            _localProfil['foto_wajah'].toString().trim().isNotEmpty);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFE8630A).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const AppIcon.duotone(
              SolarIconsBoldDuotone.userCircle,
              color: Color(0xFFE8630A),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Kelola Profil Saya',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildEditableRow(
                label: 'Nama Lengkap',
                value: (_localProfil['nama'] ?? '-').toString(),
                icon: SolarIconsBoldDuotone.user,
                cardBg: cardBg,
                cardBorder: cardBorder,
                textTitle: textTitle,
                onEdit: () {
                  showEditNamaDialog(
                    context,
                    profilKaryawan: _localProfil,
                    onProfilUpdated: _handleProfilUpdated,
                  );
                },
              ),
              const SizedBox(height: 10),

              _buildEditableRow(
                label: 'Email Kantor',
                value: (_localProfil['email'] ?? '-').toString(),
                icon: SolarIconsBoldDuotone.letter,
                cardBg: cardBg,
                cardBorder: cardBorder,
                textTitle: textTitle,
                onEdit: () {
                  showEditEmailDialog(
                    context,
                    profilKaryawan: _localProfil,
                    onProfilUpdated: _handleProfilUpdated,
                  );
                },
              ),
              const SizedBox(height: 10),

              _buildEditableRow(
                label: 'No. Telepon',
                value: (_localProfil['no_Tlp'] ??
                        _localProfil['no_hp'] ??
                        _localProfil['telepon'] ??
                        '-')
                    .toString(),
                icon: SolarIconsBoldDuotone.phone,
                cardBg: cardBg,
                cardBorder: cardBorder,
                textTitle: textTitle,
                onEdit: () {
                  showEditTeleponDialog(
                    context,
                    profilKaryawan: _localProfil,
                    onProfilUpdated: _handleProfilUpdated,
                  );
                },
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppIcon.duotone(
                                SolarIconsBoldDuotone.faceScanSquare,
                                size: 18,
                                color: Color(0xFFE8630A),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Wajah Biometrik',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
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
                                  onTap: () {
                                    Navigator.pop(context);
                                    widget.onBukaBiometrik?.call();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF001E6C),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AppIcon.duotone(
                                          SolarIconsBoldDuotone.camera,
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
                      const SizedBox(height: 6),
                      const Text(
                        'Pendaftaran biometrik hanya 1x. Hubungi Admin jika diperlukan untuk mereset Biometrik Wajah.',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              InkWell(
                onTap: () {
                  showUbahPasswordDialog(
                    context,
                    profilKaryawan: _localProfil,
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Row(
                    children: [
                      const AppIcon.duotone(
                        SolarIconsBoldDuotone.keySquare,
                        color: Color(0xFFE8630A),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ubah Password Akun',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              'Perbarui kata sandi secara berkala',
                              style: TextStyle(color: Color(0xFF64748B), fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                      const AppIcon.duotone(
                        SolarIconsBoldDuotone.altArrowRight,
                        color: Color(0xFF64748B),
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    );
  }

  Widget _buildEditableRow({
    required String label,
    required String value,
    required SolarIconData icon,
    required Color cardBg,
    required Color cardBorder,
    required Color textTitle,
    required VoidCallback onEdit,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              AppIcon.duotone(
                icon,
                size: 18,
                color: const Color(0xFFE8630A),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 10.5),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    style: TextStyle(
                      color: textTitle,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GestureDetector(
            onTap: onEdit,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFF035397).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const AppIcon.duotone(
                SolarIconsBoldDuotone.pen2,
                color: Color(0xFFE8630A),
                size: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showEditNamaDialog(
  BuildContext context, {
  required Map<String, dynamic> profilKaryawan,
  required ValueChanged<Map<String, dynamic>> onProfilUpdated,
}) async {
  final namaCtrl = TextEditingController(text: (profilKaryawan['nama'] ?? '').toString());
  String? errorText;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const AppIcon.duotone(
                SolarIconsBoldDuotone.user,
                color: Color(0xFFE8630A),
                size: 22,
              ),
              const SizedBox(width: 8),
              const Text('Perbarui Nama', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nama lengkap sesuai identitas karyawan.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: namaCtrl,
                keyboardType: TextInputType.name,
                textCapitalization: TextCapitalization.words,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\.,']")),
                  LengthLimitingTextInputFormatter(50),
                ],
                maxLength: 50,
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap',
                  hintText: 'Nama lengkap Anda',
                  errorText: errorText,
                  counterText: '',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(12),
                    child: AppIcon.duotone(
                      SolarIconsBoldDuotone.user,
                      color: Color(0xFFE8630A),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001E6C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final val = namaCtrl.text.trim();
                if (val.isEmpty) {
                  setDialogState(() => errorText = 'Nama tidak boleh kosong.');
                  return;
                }
                if (val.length < 2) {
                  setDialogState(() => errorText = 'Nama minimal 2 karakter.');
                  return;
                }
                if (val.length > 50) {
                  setDialogState(() => errorText = 'Nama maksimal 50 karakter.');
                  return;
                }
                if (RegExp(r'[0-9]').hasMatch(val)) {
                  setDialogState(() => errorText = 'Nama hanya boleh berupa huruf (tanpa angka).');
                  return;
                }
                final regexHurufSpasi = RegExp(r"^[a-zA-Z\s\.,']+$");
                if (!regexHurufSpasi.hasMatch(val)) {
                  setDialogState(() => errorText = 'Nama hanya boleh berupa huruf dan spasi.');
                  return;
                }

                try {
                  final idKaryawan = profilKaryawan['id_Karyawan'];
                  final request = http.MultipartRequest(
                    'PUT',
                    Uri.parse('${ApiService.baseUrl}/admin/karyawan/$idKaryawan'),
                  );
                  request.fields['nama'] = val;
                  request.fields['email'] = (profilKaryawan['email'] ?? '').toString();
                  request.fields['no_Tlp'] = (profilKaryawan['no_Tlp'] ??
                          profilKaryawan['no_hp'] ??
                          profilKaryawan['telepon'] ??
                          '')
                      .toString();
                  request.fields['jabatan'] = (profilKaryawan['jabatan'] ?? 'FP').toString();

                  final streamedRes = await request.send();
                  if (streamedRes.statusCode == 200) {
                    final updated = Map<String, dynamic>.from(profilKaryawan);
                    updated['nama'] = val;
                    onProfilUpdated(updated);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      tampilkanToastSukses(context, 'Nama berhasil diperbarui!');
                    }
                  } else {
                    setDialogState(() => errorText = 'Gagal menyimpan ke server (${streamedRes.statusCode}).');
                  }
                } catch (e) {
                  setDialogState(() => errorText = 'Error: $e');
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

Future<void> showEditEmailDialog(
  BuildContext context, {
  required Map<String, dynamic> profilKaryawan,
  required ValueChanged<Map<String, dynamic>> onProfilUpdated,
}) async {
  final emailCtrl = TextEditingController(text: (profilKaryawan['email'] ?? '').toString());
  String? errorText;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const AppIcon.duotone(
                SolarIconsBoldDuotone.letter,
                color: Color(0xFFE8630A),
                size: 22,
              ),
              const SizedBox(width: 8),
              const Text('Perbarui Email Kantor', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Digunakan untuk notifikasi & akun presensi.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  LengthLimitingTextInputFormatter(100),
                ],
                maxLength: 100,
                onChanged: (_) {
                  if (errorText != null) {
                    setDialogState(() => errorText = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Alamat Email',
                  hintText: 'nama@perusahaan.co.id',
                  errorText: errorText,
                  errorMaxLines: 3,
                  errorStyle: const TextStyle(fontSize: 11, height: 1.25),
                  counterText: '',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(12),
                    child: AppIcon.duotone(
                      SolarIconsBoldDuotone.letter,
                      color: Color(0xFFE8630A),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001E6C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final val = emailCtrl.text.trim().toLowerCase();
                if (val.isEmpty) {
                  setDialogState(() => errorText = 'Alamat email tidak boleh kosong.');
                  return;
                }
                if (val.length > 100) {
                  setDialogState(() => errorText = 'Alamat email maksimal 100 karakter.');
                  return;
                }
                final emailRegex = RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)*\.[a-zA-Z]{2,}$");
                if (!emailRegex.hasMatch(val) || val.contains('..')) {
                  setDialogState(() => errorText = 'Format email tidak valid (contoh: nama@gmail.com).');
                  return;
                }

                try {
                  final idKaryawan = profilKaryawan['id_Karyawan'];
                  final request = http.MultipartRequest(
                    'PUT',
                    Uri.parse('${ApiService.baseUrl}/admin/karyawan/$idKaryawan'),
                  );
                  request.fields['nama'] = (profilKaryawan['nama'] ?? '').toString();
                  request.fields['email'] = val;
                  request.fields['no_Tlp'] = (profilKaryawan['no_Tlp'] ??
                          profilKaryawan['no_hp'] ??
                          profilKaryawan['telepon'] ??
                          '')
                      .toString();
                  request.fields['jabatan'] = (profilKaryawan['jabatan'] ?? 'FP').toString();

                  final streamedRes = await request.send();
                  if (streamedRes.statusCode == 200) {
                    final updated = Map<String, dynamic>.from(profilKaryawan);
                    updated['email'] = val;
                    onProfilUpdated(updated);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      tampilkanToastSukses(context, 'Email berhasil diperbarui!');
                    }
                  } else {
                    final respBody = await streamedRes.stream.bytesToString();
                    try {
                      final data = jsonDecode(respBody);
                      String msg = data['message'] ?? 'Gagal menyimpan ke server (${streamedRes.statusCode}).';
                      if (msg.contains('Duplicate entry') ||
                          msg.contains('ER_DUP_ENTRY') ||
                          msg.toLowerCase().contains('email sudah digunakan')) {
                        msg = 'Alamat email sudah digunakan oleh karyawan lain!';
                      }
                      setDialogState(() => errorText = msg);
                    } catch (_) {
                      setDialogState(() => errorText = 'Gagal menyimpan ke server (${streamedRes.statusCode}).');
                    }
                  }
                } catch (e) {
                  setDialogState(() => errorText = 'Error: $e');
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

Future<void> showEditTeleponDialog(
  BuildContext context, {
  required Map<String, dynamic> profilKaryawan,
  required ValueChanged<Map<String, dynamic>> onProfilUpdated,
}) async {
  final tlpCtrl = TextEditingController(
    text: (profilKaryawan['no_Tlp'] ??
            profilKaryawan['no_hp'] ??
            profilKaryawan['telepon'] ??
            '')
        .toString(),
  );
  String? errorText;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const AppIcon.duotone(
                SolarIconsBoldDuotone.phone,
                color: Color(0xFFE8630A),
                size: 22,
              ),
              const SizedBox(width: 8),
              const Text('Perbarui No. Telepon', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pastikan nomor aktif dan dapat dihubungi.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: tlpCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: const [
                  IndoPhoneInputFormatter(),
                ],
                maxLength: 15,
                onChanged: (_) {
                  if (errorText != null) {
                    setDialogState(() => errorText = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Nomor Telepon',
                  hintText: '+628xxxxxxxxxx',
                  errorText: errorText,
                  errorMaxLines: 3,
                  errorStyle: const TextStyle(fontSize: 11, height: 1.25),
                  counterText: '',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(12),
                    child: AppIcon.duotone(
                      SolarIconsBoldDuotone.phone,
                      color: Color(0xFFE8630A),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001E6C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final val = tlpCtrl.text.trim();
                final afterPrefix = val.startsWith('+62') ? val.substring(3) : val;

                if (val.isEmpty || val == '+62') {
                  setDialogState(() => errorText = 'Nomor telepon tidak boleh kosong.');
                  return;
                }
                if (!val.startsWith('+628')) {
                  setDialogState(() => errorText = 'Nomor telepon harus diawali 8 setelah +62.');
                  return;
                }
                if (afterPrefix.length < 9) {
                  setDialogState(() => errorText =
                      'Nomor telepon belum lengkap (minimal 9 digit setelah +62).');
                  return;
                }
                if (val.length > 15) {
                  setDialogState(() => errorText = 'Nomor telepon maksimal 15 karakter termasuk +62.');
                  return;
                }

                try {
                  final idKaryawan = profilKaryawan['id_Karyawan'];
                  final request = http.MultipartRequest(
                    'PUT',
                    Uri.parse('${ApiService.baseUrl}/admin/karyawan/$idKaryawan'),
                  );
                  request.fields['nama'] = (profilKaryawan['nama'] ?? '').toString();
                  request.fields['email'] = (profilKaryawan['email'] ?? '').toString();
                  request.fields['no_Tlp'] = val;
                  request.fields['jabatan'] = (profilKaryawan['jabatan'] ?? 'FP').toString();

                  final streamedRes = await request.send();
                  if (streamedRes.statusCode == 200) {
                    final updated = Map<String, dynamic>.from(profilKaryawan);
                    updated['no_Tlp'] = val;
                    onProfilUpdated(updated);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      tampilkanToastSukses(context, 'Nomor telepon berhasil diperbarui!');
                    }
                  } else {
                    final respBody = await streamedRes.stream.bytesToString();
                    try {
                      final data = jsonDecode(respBody);
                      String msg = data['message'] ?? 'Gagal menyimpan ke server (${streamedRes.statusCode}).';
                      if (msg.contains('Duplicate entry') ||
                          msg.contains('ER_DUP_ENTRY') ||
                          msg.toLowerCase().contains('sudah digunakan') ||
                          msg.toLowerCase().contains('sudah dipakai')) {
                        msg = 'Nomor telepon sudah digunakan oleh Akun Karyawan lain, masukkan nomor telepon lain!';
                      }
                      setDialogState(() => errorText = msg);
                    } catch (_) {
                      setDialogState(() => errorText = 'Gagal menyimpan ke server (${streamedRes.statusCode}).');
                    }
                  }
                } catch (e) {
                  setDialogState(() => errorText = 'Error: $e');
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
