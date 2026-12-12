import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import 'karyawan/karyawan_dashboard.dart';
import 'admin/admin_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _sembunyikanPassword = true;
  bool _ingatPerangkat = true;

  String? _emailError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final remember = prefs.getBool('remember_device') ?? true;
      final savedEmail = prefs.getString('saved_email') ?? '';
      if (mounted) {
        setState(() {
          _ingatPerangkat = remember;
          if (remember && savedEmail.isNotEmpty) {
            _emailController.text = savedEmail;
          }
        });
      }
    } catch (_) {}
  }

  bool _validateForm() {
    setState(() {
      _emailError = null;
      _passwordError = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    bool isValid = true;

    final emailRegex = RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)*\.[a-zA-Z]{2,}$");
    if (email.isEmpty) {
      setState(() => _emailError = 'Email wajib diisi.');
      isValid = false;
    } else if (!emailRegex.hasMatch(email) || email.contains('..')) {
      setState(() => _emailError = 'Format email tidak valid (contoh: nama@perusahaan.com).');
      isValid = false;
    }

    if (password.isEmpty) {
      setState(() => _passwordError = 'Password wajib diisi.');
      isValid = false;
    }

    return isValid;
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (!_validateForm()) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      final res = await ApiService.login(email, password);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (res['statusCode'] == 200) {
        final role = res['body']['role'];
        final userData = res['body']['data'];
        final prefs = await SharedPreferences.getInstance();

        await prefs.setString('token', res['body']['token']);
        await prefs.setString('nama', userData['nama'] ?? '');
        await prefs.setString('role', role);

        if (_ingatPerangkat) {
          await prefs.setBool('remember_device', true);
          await prefs.setString('saved_email', email);
        } else {
          await prefs.setBool('remember_device', false);
          await prefs.remove('saved_email');
        }

        if (!mounted) return;

        if (role == 'Admin') {
          await prefs.setInt('id_user', userData['id_Admin']);
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => AdminDashboard(adminData: userData)),
          );
        } else {
          await prefs.setInt('id_user', userData['id_Karyawan']);
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => KaryawanDashboard(karyawanData: userData)),
          );
        }
      } else {
        if (!mounted) return;
        final errorMsg = res['body']['message'] ?? 'Login Gagal. Silakan periksa kembali email dan kata sandi Anda.';
        _showErrorSnackBar(errorMsg);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showErrorSnackBar('Gagal terhubung ke server: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const AppIcon.duotone(
              SolarIconsBoldDuotone.dangerCircle,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    const navyPrimary = Color(0xFF001E6C);
    const oceanBlue = Color(0xFF035397);
    const emberOrange = Color(0xFFE8630A);
    const sunYellow = Color(0xFFFCD900);
    final canvasBg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final inputBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final inputBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : navyPrimary;
    const slateSub = Color(0xFF64748B);
    const slatePlaceholder = Color(0xFF94A3B8);
    const iconAccent = emberOrange;
    final subTextColor = isDark ? const Color(0xFF94A3B8) : slateSub;

    return Scaffold(
      backgroundColor: canvasBg,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
              child: Container(
                width: double.infinity,
                color: navyPrimary,
                child: Stack(
                  children: [
                    Positioned(
                      right: -56,
                      top: -56,
                      child: Container(
                        width: 208,
                        height: 208,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: oceanBlue.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -48,
                      top: 80,
                      child: Container(
                        width: 144,
                        height: 144,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: oceanBlue.withValues(alpha: 0.30),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 40,
                      bottom: 30,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: emberOrange.withValues(alpha: 0.15),
                        ),
                      ),
                    ),

                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 68),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: sunYellow,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'VIFFX MOBILE',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.8),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                                const ThemeToggle(onColoredBar: true),
                              ],
                            ),

                            const SizedBox(height: 16),

                            Container(
                              width: 84,
                              height: 84,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF001242).withValues(alpha: 0.38),
                                    blurRadius: 30,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: const PtVictoryLogo(size: 52),
                            ),

                            const SizedBox(height: 14),

                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00144A).withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                              ),
                              child: const Text(
                                'TapIn',
                                style: TextStyle(
                                  color: emberOrange,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            const Text(
                              'PT Victory International Futures',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Cabang Malang',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFDBEAFE),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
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

            Transform.translate(
              offset: const Offset(0, -42),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.35 : 0.12),
                            blurRadius: 30,
                            offset: const Offset(0, 12),
                          ),
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.20 : 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Masuk ke Akun Anda',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Gunakan email kantor dan kata sandi yang terdaftar.',
                            style: TextStyle(
                              color: slateSub,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          const SizedBox(height: 20),

                          Text(
                            'Email',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) {
                              if (_emailError != null) setState(() => _emailError = null);
                            },
                            style: TextStyle(
                              color: textColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: 'nama@perusahaan.co.id',
                              hintStyle: const TextStyle(
                                color: slatePlaceholder,
                                fontSize: 12.5,
                                fontWeight: FontWeight.normal,
                              ),
                              filled: true,
                              fillColor: inputBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              prefixIcon: Padding(
                                padding: const EdgeInsets.all(12),
                                child: AppIcon.duotone(
                                  SolarIconsBoldDuotone.letter,
                                  color: iconAccent,
                                  size: 19,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: _emailError != null ? const Color(0xFFDC2626) : inputBorder,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: _emailError != null ? const Color(0xFFDC2626) : oceanBlue,
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),
                          if (_emailError != null) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const AppIcon.duotone(
                                  SolarIconsBoldDuotone.dangerCircle,
                                  color: Color(0xFFDC2626),
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _emailError!,
                                  style: const TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 16),

                          Text(
                            'Password',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _passwordController,
                            obscureText: _sembunyikanPassword,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              if (!_isLoading) _handleLogin();
                            },
                            onChanged: (_) {
                              if (_passwordError != null) setState(() => _passwordError = null);
                            },
                            style: TextStyle(
                              color: textColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Masukkan password Anda',
                              hintStyle: const TextStyle(
                                color: slatePlaceholder,
                                fontSize: 12.5,
                                fontWeight: FontWeight.normal,
                              ),
                              filled: true,
                              fillColor: inputBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              prefixIcon: Padding(
                                padding: const EdgeInsets.all(12),
                                child: AppIcon.duotone(
                                  SolarIconsBoldDuotone.lock,
                                  color: iconAccent,
                                  size: 19,
                                ),
                              ),
                              suffixIcon: IconButton(
                                tooltip: _sembunyikanPassword ? 'Tampilkan password' : 'Sembunyikan password',
                                icon: AppIcon.duotone(
                                  _sembunyikanPassword
                                      ? SolarIconsBoldDuotone.eye
                                      : SolarIconsBoldDuotone.eyeClosed,
                                  color: subTextColor,
                                  size: 19,
                                ),
                                onPressed: () {
                                  setState(() => _sembunyikanPassword = !_sembunyikanPassword);
                                },
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: _passwordError != null ? const Color(0xFFDC2626) : inputBorder,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: _passwordError != null ? const Color(0xFFDC2626) : oceanBlue,
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),
                          if (_passwordError != null) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const AppIcon.duotone(
                                  SolarIconsBoldDuotone.dangerCircle,
                                  color: Color(0xFFDC2626),
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _passwordError!,
                                  style: const TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 12),

                          GestureDetector(
                            onTap: () {
                              setState(() => _ingatPerangkat = !_ingatPerangkat);
                            },
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: Checkbox(
                                    value: _ingatPerangkat,
                                    activeColor: isDark ? const Color(0xFF2563EB) : navyPrimary,
                                    checkColor: Colors.white,
                                    side: BorderSide(color: subTextColor),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                    onChanged: (val) {
                                      setState(() => _ingatPerangkat = val ?? false);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Ingat perangkat ini',
                                  style: TextStyle(
                                    color: subTextColor,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          Container(
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: navyPrimary.withValues(alpha: 0.28),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: navyPrimary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _isLoading ? null : _handleLogin,
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        AppIcon.duotone(
                                          SolarIconsBoldDuotone.login2,
                                          color: sunYellow,
                                          size: 19,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'MASUK',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.8,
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
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Text(
                '© 2026 PT Victory International Futures • Cabang Malang',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: slatePlaceholder,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PtVictoryLogo extends StatelessWidget {
  final double size;
  const PtVictoryLogo({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PtVictoryLogoPainter(),
      ),
    );
  }
}

class _PtVictoryLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / 100.0;
    final double scaleY = size.height / 100.0;

    canvas.save();
    canvas.scale(scaleX, scaleY);

    final paintNavy = Paint()
      ..color = const Color(0xFF001E6C)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final paintOrange = Paint()
      ..color = const Color(0xFFE8630A)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path1 = Path()
      ..moveTo(10, 5)
      ..lineTo(88, 5)
      ..lineTo(80, 13)
      ..lineTo(18, 13)
      ..close();
    canvas.drawPath(path1, paintNavy);

    final path2 = Path()
      ..moveTo(90, 5)
      ..lineTo(96, 5)
      ..lineTo(96, 11)
      ..lineTo(11, 96)
      ..lineTo(5, 96)
      ..lineTo(5, 90)
      ..close();
    canvas.drawPath(path2, paintNavy);

    final path3 = Path()
      ..moveTo(87, 22)
      ..lineTo(96, 13)
      ..lineTo(96, 92)
      ..lineTo(87, 83)
      ..close();
    canvas.drawPath(path3, paintNavy);

    final path4 = Path()
      ..moveTo(73, 37)
      ..lineTo(82, 28)
      ..lineTo(82, 77)
      ..lineTo(73, 68)
      ..close();
    canvas.drawPath(path4, paintOrange);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}