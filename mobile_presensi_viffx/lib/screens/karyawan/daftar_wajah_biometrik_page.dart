import 'dart:async';
import 'dart:convert';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:screen_brightness/screen_brightness.dart';
import '../../services/api_service.dart';
import '../../widgets/app_icon.dart';

class DaftarWajahBiometrikPage extends StatefulWidget {
  final Map<String, dynamic> karyawanData;
  const DaftarWajahBiometrikPage({super.key, required this.karyawanData});

  @override
  State<DaftarWajahBiometrikPage> createState() => _DaftarWajahBiometrikPageState();
}

class _DaftarWajahBiometrikPageState extends State<DaftarWajahBiometrikPage>
    with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isCapturing = false;
  bool _isScanning = false;
  bool _isSuccess = false;
  bool _flashOn = false;
  bool _brightnessChanged = false;
  String? _errorMsg;

  late AnimationController _laserController;
  String _livenessPillText = 'Hadapkan wajah lurus ke kamera untuk pendaftaran';

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _errorMsg = 'Kamera tidak ditemukan pada perangkat ini.');
        }
        return;
      }

      CameraDescription frontCam = cameras.first;
      for (final cam in cameras) {
        if (cam.lensDirection == CameraLensDirection.front) {
          frontCam = cam;
          break;
        }
      }

      final controller = CameraController(
        frontCam,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isCameraInitialized = true;
        _errorMsg = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _errorMsg = 'Gagal mengaktifkan kamera depan: $e');
      }
    }
  }

  Future<void> _toggleFlash() async {
    final nextFlash = !_flashOn;
    setState(() => _flashOn = nextFlash);

    try {
      if (nextFlash) {
        await ScreenBrightness.instance.setApplicationScreenBrightness(1.0);
        _brightnessChanged = true;
      } else {
        await ScreenBrightness.instance.resetApplicationScreenBrightness();
        _brightnessChanged = false;
      }
    } catch (_) {}

    final cam = _cameraController;
    if (cam != null && cam.value.isInitialized) {
      try {
        await cam.setFlashMode(nextFlash ? FlashMode.torch : FlashMode.off);
      } catch (_) {}
    }
  }

  Future<void> _restoreScreenBrightness() async {
    if (_brightnessChanged) {
      try {
        await ScreenBrightness.instance.resetApplicationScreenBrightness();
        _brightnessChanged = false;
      } catch (_) {}
    }
    final cam = _cameraController;
    if (cam != null && cam.value.isInitialized) {
      try {
        await cam.setFlashMode(FlashMode.off);
      } catch (_) {}
    }
  }

  Future<void> _ambilDanDaftarkanBiometrik() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized || _isCapturing) return;

    setState(() {
      _isCapturing = true;
      _isScanning = true;
      _livenessPillText = 'Merekam titik biometrik wajah... Kedipkan mata';
    });

    try {
      final xfile = await _cameraController!.takePicture();
      final bytes = await xfile.readAsBytes();

      final idKaryawan = widget.karyawanData['id_Karyawan'];
      final request = http.MultipartRequest(
        'PUT',
        Uri.parse('${ApiService.baseUrl}/admin/karyawan/$idKaryawan'),
      );

      request.fields['nama'] = (widget.karyawanData['nama'] ?? '').toString();
      request.fields['email'] = (widget.karyawanData['email'] ?? '').toString();
      request.fields['no_Tlp'] = (widget.karyawanData['no_Tlp'] ?? widget.karyawanData['no_hp'] ?? widget.karyawanData['telepon'] ?? '').toString();
      request.fields['jabatan'] = (widget.karyawanData['jabatan'] ?? 'FP').toString();

      request.files.add(
        http.MultipartFile.fromBytes(
          'data_wajah',
          bytes,
          filename: 'biometrik_${idKaryawan}_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );

      final streamedRes = await request.send();
      final respStr = await streamedRes.stream.bytesToString();
      final decoded = jsonDecode(respStr);

      if (streamedRes.statusCode == 200) {
        if (!mounted) return;
        setState(() {
          _isScanning = false;
          _isSuccess = true;
          _livenessPillText = 'Perekaman wajah selesai!';
        });

        _showSuccessDialog(decoded['data'] ?? {
          ...widget.karyawanData,
          'data_wajah': 'terdaftar',
        });
      } else {
        throw Exception(decoded['message'] ?? 'Gagal menyimpan wajah biometrik (${streamedRes.statusCode})');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _isScanning = false;
          _livenessPillText = 'Hadapkan wajah lurus ke kamera untuk pendaftaran';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFDC2626),
            content: Text('Pendaftaran biometrik gagal: $e'),
          ),
        );
      }
    }
  }

  void _showSuccessDialog(dynamic updatedData) {
    final nama = widget.karyawanData['nama'] ?? 'Karyawan';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFEF3C7),
                  ),
                  child: const Center(
                    child: AppIcon.duotone(
                      SolarIconsBoldDuotone.checkCircle,
                      color: Color(0xFF001E6C),
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pendaftaran Wajah Berhasil!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF001E6C),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Data biometrik $nama telah tersimpan untuk presensi.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Status', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Biometrik Aktif',
                              style: TextStyle(
                                color: Color(0xFF16A34A),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Data Biometrik',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Data wajah berhasil tersimpan',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                color: Color(0xFF001E6C),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001E6C),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 2,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context, updatedData);
                    },
                    child: const Text(
                      'Selesai & Kembali ke Profil',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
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
  void dispose() {
    _restoreScreenBrightness();
    _laserController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF001E6C),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF035397),
              Color(0xFF001E6C),
              Color(0xFF001242),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        await _restoreScreenBrightness();
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF035397).withValues(alpha: 0.65),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: const Center(
                          child: AppIcon.duotone(
                            SolarIconsBoldDuotone.altArrowLeft,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const Text(
                      'Daftar Wajah Biometrik',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    GestureDetector(
                      onTap: _toggleFlash,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF035397).withValues(alpha: 0.65),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: Center(
                          child: AppIcon.duotone(
                            _flashOn
                                ? SolarIconsBoldDuotone.flashlightOn
                                : SolarIconsBoldDuotone.flashlight,
                            color: _flashOn ? const Color(0xFFFCD900) : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 1),

              Center(
                child: Container(
                  width: 240,
                  height: 312,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(120),
                    border: Border.all(
                      color: _isSuccess
                          ? const Color(0xFF10B981)
                          : (_isScanning ? const Color(0xFFFCD900) : Colors.white.withValues(alpha: 0.90)),
                      width: 3.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF001242).withValues(alpha: 0.75),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(117),
                    child: Stack(
                      alignment: Alignment.center,
                      fit: StackFit.expand,
                      children: [
                        if (_isCameraInitialized && _cameraController != null)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return SizedBox(
                                width: constraints.maxWidth,
                                height: constraints.maxHeight,
                                child: FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: 100,
                                    height: 100 * _cameraController!.value.aspectRatio,
                                    child: CameraPreview(_cameraController!),
                                  ),
                                ),
                              );
                            },
                          )
                        else if (_errorMsg != null)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const AppIcon.duotone(
                                    SolarIconsBoldDuotone.dangerCircle,
                                    color: Color(0xFFEF4444),
                                    size: 36,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _errorMsg!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                                  ),
                                  const SizedBox(height: 10),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF035397),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    ),
                                    onPressed: _initCamera,
                                    child: const Text('Coba Lagi', style: TextStyle(fontSize: 11)),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: Color(0xFFFCD900), strokeWidth: 2.5),
                                SizedBox(height: 10),
                                Text(
                                  'Menghidupkan Kamera Depan...',
                                  style: TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),

                        IgnorePointer(
                          child: Container(
                            margin: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(105),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),

                        if (_isScanning)
                          AnimatedBuilder(
                            animation: _laserController,
                            builder: (context, _) {
                              final double topPos = 20.0 + (_laserController.value * 265.0);
                              return Positioned(
                                top: topPos,
                                left: 0,
                                right: 0,
                                child: Container(
                                  height: 3.5,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        Color(0xFFFCD900),
                                        Colors.transparent,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFE8630A).withValues(alpha: 0.85),
                                        blurRadius: 18,
                                        spreadRadius: 3,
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
                ),
              ),

              const Spacer(flex: 1),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF001E6C).withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF035397)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Text(
                        _livenessPillText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE8630A),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFE8630A).withValues(alpha: 0.5),
                          disabledForegroundColor: Colors.white70,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 6,
                          shadowColor: const Color(0xFFE8630A).withValues(alpha: 0.45),
                        ),
                        onPressed: (_isCameraInitialized && !_isCapturing && !_isSuccess)
                            ? _ambilDanDaftarkanBiometrik
                            : null,
                        icon: const AppIcon.duotone(
                          SolarIconsBoldDuotone.faceScanSquare,
                          color: Colors.white,
                          secondaryColor: Color(0xFFFCD900),
                          size: 20,
                        ),
                        label: Text(
                          _isCapturing ? 'Merekam Biometrik...' : 'Rekam Wajah Biometrik',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                      ),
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
}
