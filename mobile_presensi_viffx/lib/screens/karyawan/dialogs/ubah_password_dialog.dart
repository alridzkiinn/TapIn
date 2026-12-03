import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/success_toast.dart';

Future<bool?> showUbahPasswordDialog(
  BuildContext context, {
  required Map<String, dynamic> profilKaryawan,
  VoidCallback? onSuccess,
}) async {
  final res = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => UbahPasswordDialog(
      profilKaryawan: profilKaryawan,
      onSuccess: onSuccess,
    ),
  );
  if (res == true && context.mounted) {
    showAutoCloseSuccessPopup(
      context,
      'Password akun berhasil diperbarui!',
    );
  }
  return res;
}

class UbahPasswordDialog extends StatefulWidget {
  final Map<String, dynamic> profilKaryawan;
  final VoidCallback? onSuccess;

  const UbahPasswordDialog({
    super.key,
    required this.profilKaryawan,
    this.onSuccess,
  });

  @override
  State<UbahPasswordDialog> createState() => _UbahPasswordDialogState();
}

class _UbahPasswordDialogState extends State<UbahPasswordDialog> {
  final TextEditingController _passLamaCtrl = TextEditingController();
  final TextEditingController _passBaruCtrl = TextEditingController();
  final TextEditingController _konfirmasiPassCtrl = TextEditingController();
  final FocusNode _passLamaFocus = FocusNode();
  final FocusNode _passBaruFocus = FocusNode();

  bool _hidePassLama = true;
  bool _hidePassBaru = true;
  bool _hideKonfirmasi = true;
  bool _isSubmitting = false;

  String? _errorTextPassBaru;
  String? _errorTextKonfirmasi;

  @override
  void dispose() {
    _passLamaCtrl.dispose();
    _passBaruCtrl.dispose();
    _konfirmasiPassCtrl.dispose();
    _passLamaFocus.dispose();
    _passBaruFocus.dispose();
    super.dispose();
  }

  String? _cekKeamananPasswordBaru(String teks) {
    final v = teks.trim();
    if (v.isEmpty) {
      return 'Password baru tidak boleh kosong!';
    }
    if (v.length < 8) {
      return 'Password baru minimal harus 8 karakter!';
    }
    if (v.length > 255) {
      return 'Password ditolak! Maksimal 255 karakter.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(v)) {
      return 'Password wajib mengandung minimal 1 huruf kapital (A-Z)!';
    }
    if (!RegExp(r'[a-z]').hasMatch(v)) {
      return 'Password wajib mengandung minimal 1 huruf kecil (a-z)!';
    }
    if (!RegExp(r'[0-9]').hasMatch(v)) {
      return 'Password wajib mengandung minimal 1 angka (0-9)!';
    }
    if (!RegExp(r'[!@#$%*]').hasMatch(v)) {
      return r'Password wajib mengandung karakter spesial (!, @, #, $, %, *)!';
    }
    if (_passLamaCtrl.text.trim().isNotEmpty && v == _passLamaCtrl.text.trim()) {
      return 'Password baru tidak boleh sama dengan password lama!';
    }
    return null;
  }

  Widget _buildSyaratItem(String label, bool terpenuhi) {
    final warna = terpenuhi ? context.fg(Colors.green.shade700) : Colors.grey;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          AppIcon(
            terpenuhi ? 'check-circle' : 'x-circle',
            size: 14,
            color: warna,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: warna,
                fontWeight: terpenuhi ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _tampilkanPopupPeringatanPassword({
    required String judul,
    required String pesan,
    bool fokusKePassLama = false,
    bool fokusKePassBaru = false,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (alertCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.red.shade400, width: 1.5),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.tint(Colors.red.shade50),
                  shape: BoxShape.circle,
                ),
                child: AppIcon(
                  'alert-circle',
                  size: 40,
                  color: context.fg(Colors.red.shade700),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                judul,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: context.fg(Colors.red.shade700),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                pesan,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(alertCtx);
                    if (fokusKePassLama) {
                      _passLamaCtrl.clear();
                      _passLamaFocus.requestFocus();
                    } else if (fokusKePassBaru) {
                      _passBaruFocus.requestFocus();
                    }
                  },
                  icon: const AppIcon('rotate-ccw', size: 18, color: Colors.white),
                  label: const Text(
                    'Masukkan Ulang',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _evaluasiFormPassword() {
    setState(() {
      if (_passBaruCtrl.text.isEmpty) {
        _errorTextPassBaru = null;
      } else {
        _errorTextPassBaru = _cekKeamananPasswordBaru(_passBaruCtrl.text);
      }

      if (_konfirmasiPassCtrl.text.isEmpty) {
        _errorTextKonfirmasi = null;
      } else if (_konfirmasiPassCtrl.text != _passBaruCtrl.text) {
        _errorTextKonfirmasi =
            'Password ulang belum cocok dengan password baru!';
      } else {
        _errorTextKonfirmasi = null;
      }
    });
  }

  Future<void> _submitPassword() async {
    final passLama = _passLamaCtrl.text.trim();
    final passBaru = _passBaruCtrl.text.trim();
    final konfirmasi = _konfirmasiPassCtrl.text.trim();

    if (passLama.isEmpty || passBaru.isEmpty || konfirmasi.isEmpty) {
      await _tampilkanPopupPeringatanPassword(
        judul: 'Form Belum Lengkap',
        pesan: 'Ketiga form password wajib diisi!',
        fokusKePassLama: passLama.isEmpty,
        fokusKePassBaru: passLama.isNotEmpty && passBaru.isEmpty,
      );
      return;
    }

    final errKeamanan = _cekKeamananPasswordBaru(passBaru);
    if (errKeamanan != null) {
      setState(() => _errorTextPassBaru = errKeamanan);
      await _tampilkanPopupPeringatanPassword(
        judul: 'Password Belum Aman',
        pesan: errKeamanan,
        fokusKePassBaru: true,
      );
      return;
    }

    if (passBaru != konfirmasi) {
      setState(() {
        _errorTextKonfirmasi =
            'Password ulang tidak sesuai dengan password baru!';
      });
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final idKaryawan = widget.profilKaryawan['id_Karyawan'];
      final res = await http.put(
        Uri.parse('${ApiService.baseUrl}/admin/karyawan/$idKaryawan/password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'password_lama': passLama,
          'password_baru': passBaru,
        }),
      );

      final decoded = jsonDecode(res.body);
      if (res.statusCode == 200) {
        if (!mounted) return;
        Navigator.pop(context, true);
        widget.onSuccess?.call();
      } else {
        if (mounted) {
          await _tampilkanPopupPeringatanPassword(
            judul: 'Verifikasi Password Gagal',
            pesan: decoded['message'] ??
                'Password lama yang Anda masukkan salah!',
            fokusKePassLama: true,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        await _tampilkanPopupPeringatanPassword(
          judul: 'Kesalahan Koneksi',
          pesan: 'Terjadi kesalahan koneksi: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final teksBaru = _passBaruCtrl.text.trim();
    final punyaMin8 = teksBaru.length >= 8;
    final punyaKapital = RegExp(r'[A-Z]').hasMatch(teksBaru);
    final punyaKecil = RegExp(r'[a-z]').hasMatch(teksBaru);
    final punyaAngka = RegExp(r'[0-9]').hasMatch(teksBaru);
    final punyaSpesial = RegExp(r'[!@#$%*]').hasMatch(teksBaru);

    final isMatch = _konfirmasiPassCtrl.text.isNotEmpty &&
        _konfirmasiPassCtrl.text == _passBaruCtrl.text &&
        _errorTextPassBaru == null;

    return AlertDialog(
      title: Row(
        children: [
          AppIcon('key-round', color: context.fg(Colors.indigo)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Ubah Password Akun',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
              TextField(
                controller: _passLamaCtrl,
                focusNode: _passLamaFocus,
                obscureText: _hidePassLama,
                onChanged: (_) => _evaluasiFormPassword(),
                decoration: InputDecoration(
                  labelText: 'Silakan masukkan password lama',
                  prefixIcon: const AppIcon('key'),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: AppIcon(_hidePassLama ? 'eye-off' : 'eye'),
                    tooltip: _hidePassLama
                        ? 'Lihat Password'
                        : 'Sembunyikan Password',
                    onPressed: () =>
                        setState(() => _hidePassLama = !_hidePassLama),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _passBaruCtrl,
                focusNode: _passBaruFocus,
                obscureText: _hidePassBaru,
                onChanged: (_) => _evaluasiFormPassword(),
                decoration: InputDecoration(
                  labelText: 'Silakan masukkan password baru',
                  prefixIcon: const AppIcon('lock'),
                  border: const OutlineInputBorder(),
                  errorText: _errorTextPassBaru,
                  errorMaxLines: 2,
                  suffixIcon: IconButton(
                    icon: AppIcon(_hidePassBaru ? 'eye-off' : 'eye'),
                    tooltip: _hidePassBaru
                        ? 'Lihat Password'
                        : 'Sembunyikan Password',
                    onPressed: () =>
                        setState(() => _hidePassBaru = !_hidePassBaru),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.tint(Colors.indigo.shade50),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: context.tint(Colors.indigo.shade100),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Syarat Keamanan Password Baru:',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: context.fg(Colors.indigo.shade900),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildSyaratItem('Minimal 8 karakter', punyaMin8),
                    _buildSyaratItem(
                      'Mengandung huruf kapital (A-Z) & huruf kecil (a-z)',
                      punyaKapital && punyaKecil,
                    ),
                    _buildSyaratItem('Mengandung angka (0-9)', punyaAngka),
                    _buildSyaratItem(
                      r'Mengandung karakter spesial (!, @, #, $, %, *)',
                      punyaSpesial,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _konfirmasiPassCtrl,
                obscureText: _hideKonfirmasi,
                onChanged: (_) => _evaluasiFormPassword(),
                decoration: InputDecoration(
                  labelText: 'Silakan masukkan ulang password baru',
                  prefixIcon: AppIcon(
                    isMatch ? 'check-circle' : 'shield-check',
                    color: isMatch ? context.fg(Colors.green) : null,
                  ),
                  border: const OutlineInputBorder(),
                  errorText: _errorTextKonfirmasi,
                  helperText: isMatch
                      ? '✓ Password baru valid & sudah cocok'
                      : null,
                  helperStyle: TextStyle(
                    color: context.fg(Colors.green),
                    fontWeight: FontWeight.bold,
                  ),
                  suffixIcon: IconButton(
                    icon: AppIcon(_hideKonfirmasi ? 'eye-off' : 'eye'),
                    tooltip: _hideKonfirmasi
                        ? 'Lihat Password'
                        : 'Sembunyikan Password',
                    onPressed: () =>
                        setState(() => _hideKonfirmasi = !_hideKonfirmasi),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
          ),
          onPressed: _isSubmitting ? null : _submitPassword,
          icon: const AppIcon('save', size: 18),
          label: Text(_isSubmitting ? 'Memproses...' : 'Simpan Password'),
        ),
      ],
    );
  }
}
