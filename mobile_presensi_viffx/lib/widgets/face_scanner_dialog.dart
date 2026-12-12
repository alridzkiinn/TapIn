import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:screen_brightness/screen_brightness.dart';
import 'app_icon.dart';

class FaceScannerDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final String? initialAlamat;
  final String? initialKoordinat;
  final void Function(String alamat, String koordinat)? onLocationUpdated;

  const FaceScannerDialog({
    super.key,
    this.title = 'Verifikasi Wajah Presensi',
    this.subtitle = 'Hadapkan wajah lurus ke kamera untuk presensi',
    this.buttonText = 'Verifikasi Wajah Presensi',
    this.initialAlamat,
    this.initialKoordinat,
    this.onLocationUpdated,
  });

  static Future<XFile?> show(
    BuildContext context, {
    String title = 'Verifikasi Wajah Presensi',
    String subtitle = 'Hadapkan wajah lurus ke kamera untuk presensi',
    String buttonText = 'Verifikasi Wajah Presensi',
    String? initialAlamat,
    String? initialKoordinat,
    void Function(String alamat, String koordinat)? onLocationUpdated,
  }) {
    return Navigator.push<XFile?>(
      context,
      MaterialPageRoute(
        builder: (_) => FaceScannerDialog(
          title: title,
          subtitle: subtitle,
          buttonText: buttonText,
          initialAlamat: initialAlamat,
          initialKoordinat: initialKoordinat,
          onLocationUpdated: onLocationUpdated,
        ),
      ),
    );
  }

  @override
  State<FaceScannerDialog> createState() => _FaceScannerDialogState();
}

class _FaceScannerDialogState extends State<FaceScannerDialog>
    with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isCapturing = false;
  bool _isScanning = false;
  bool _flashOn = false;
  bool _brightnessChanged = false;
  String? _errorMsg;

  String _liveAlamat = '';
  String _liveKoordinat = '';
  bool _isLoadingLocation = false;

  late AnimationController _laserController;
  late String _livenessPillText;

  @override
  void initState() {
    super.initState();
    _livenessPillText = widget.subtitle;
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    final initAlm = widget.initialAlamat?.trim() ?? '';
    if (initAlm.isNotEmpty && !initAlm.contains('Tekan tombol')) {
      _liveAlamat = initAlm;
    }
    _liveKoordinat = widget.initialKoordinat?.trim() ?? '';

    _fetchLiveLocation(silent: _liveAlamat.isNotEmpty);

    _initCamera();
  }

  Future<void> _fetchLiveLocation({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _isLoadingLocation = true);
    }
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted && _liveAlamat.isEmpty) {
          setState(() {
            _liveAlamat = 'Izin lokasi GPS dinonaktifkan';
            _isLoadingLocation = false;
          });
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      final koord = '${pos.latitude}, ${pos.longitude}';
      String alamat = '';

      try {
        final geoRes = await http
            .get(
              Uri.parse(
                'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}',
              ),
              headers: {'User-Agent': 'PresensiVIFFXApp/1.0'},
            )
            .timeout(const Duration(seconds: 7));

        if (geoRes.statusCode == 200) {
          final geoData = jsonDecode(geoRes.body);
          alamat = (geoData['display_name'] ?? 'Malang, Jawa Timur ($koord)')
              .toString();
        } else {
          alamat = 'Malang, Jawa Timur ($koord)';
        }
      } catch (_) {
        alamat = _liveAlamat.isNotEmpty
            ? _liveAlamat
            : 'Lokasi GPS Terdeteksi ($koord)';
      }

      if (mounted) {
        setState(() {
          _liveAlamat = alamat;
          _liveKoordinat = koord;
          _isLoadingLocation = false;
        });
        widget.onLocationUpdated?.call(alamat, koord);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          if (_liveAlamat.isEmpty) {
            _liveAlamat = 'Lokasi GPS Terdeteksi';
          }
          _isLoadingLocation = false;
        });
      }
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(
            () => _errorMsg = 'Kamera tidak ditemukan pada perangkat ini.',
          );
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

  Future<void> _ambilDanVerifikasiWajah() async {
    final cam = _cameraController;
    if (cam == null || !cam.value.isInitialized || _isCapturing) return;

    setState(() {
      _isCapturing = true;
      _isScanning = true;
      _livenessPillText = 'Memverifikasi wajah... Kedipkan mata perlahan';
    });

    try {
      final xfile = await cam.takePicture();

      if (!mounted) return;

      await Future.delayed(const Duration(milliseconds: 700));

      if (mounted) {
        await _restoreScreenBrightness();
        if (mounted) {
          Navigator.pop(context, xfile);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _isScanning = false;
          _livenessPillText = widget.subtitle;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFDC2626),
            content: Text('Gagal mengambil gambar wajah: $e'),
          ),
        );
      }
    }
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
            colors: [Color(0xFF035397), Color(0xFF001E6C), Color(0xFF001242)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        await _restoreScreenBrightness();
                        if (context.mounted) {
                          Navigator.pop(context, null);
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF035397)
                              .withValues(alpha: 0.65),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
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
                    Text(
                      widget.title,
                      style: const TextStyle(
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
                          color: _flashOn
                              ? const Color(0xFFFCD900).withValues(alpha: 0.3)
                              : const Color(0xFF035397).withValues(alpha: 0.65),
                          border: Border.all(
                            color: _flashOn
                                ? const Color(0xFFFCD900)
                                : Colors.white.withValues(alpha: 0.15),
                            width: _flashOn ? 1.5 : 1.0,
                          ),
                        ),
                        child: Center(
                          child: AppIcon.duotone(
                            _flashOn
                                ? SolarIconsBoldDuotone.flashlightOn
                                : SolarIconsBoldDuotone.flashlight,
                            color: _flashOn
                                ? const Color(0xFFFCD900)
                                : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 12),
                child: Tooltip(
                  message: _liveKoordinat.isNotEmpty
                      ? 'Koordinat: $_liveKoordinat'
                      : 'Lokasi GPS Presensi',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF035397).withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoadingLocation)
                          const SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: Color(0xFFFCD900),
                            ),
                          )
                        else
                          const AppIcon.duotone(
                            SolarIconsBoldDuotone.mapPoint,
                            color: Color(0xFFFCD900),
                            size: 13,
                          ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            _liveAlamat.isNotEmpty
                                ? _liveAlamat
                                : (_isLoadingLocation
                                      ? 'Mengambil lokasi live GPS...'
                                      : 'Lokasi GPS Terdeteksi'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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
                      color: _flashOn
                          ? Colors.white
                          : _isScanning
                          ? const Color(0xFFFCD900)
                          : Colors.white.withValues(alpha: 0.90),
                      width: _flashOn ? 4.0 : 3.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _flashOn
                            ? Colors.white.withValues(alpha: 0.45)
                            : const Color(0xFF001242).withValues(alpha: 0.75),
                        blurRadius: _flashOn ? 30 : 24,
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
                                    height:
                                        100 *
                                        _cameraController!.value.aspectRatio,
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
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF035397),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                    ),
                                    onPressed: _initCamera,
                                    child: const Text(
                                      'Coba Lagi',
                                      style: TextStyle(fontSize: 11),
                                    ),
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
                                CircularProgressIndicator(
                                  color: Color(0xFFFCD900),
                                  strokeWidth: 2.5,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Menghidupkan Kamera Depan...',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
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
                              final double topPos =
                                  20.0 + (_laserController.value * 265.0);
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
                                        color: const Color(0xFFE8630A)
                                            .withValues(alpha: 0.85),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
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
                          disabledBackgroundColor: const Color(0xFFE8630A)
                              .withValues(alpha: 0.5),
                          disabledForegroundColor: Colors.white70,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 6,
                          shadowColor: const Color(0xFFE8630A)
                              .withValues(alpha: 0.45),
                        ),
                        onPressed: (_isCameraInitialized && !_isCapturing)
                            ? _ambilDanVerifikasiWajah
                            : null,
                        icon: const AppIcon.duotone(
                          SolarIconsBoldDuotone.faceScanSquare,
                          color: Colors.white,
                          secondaryColor: Color(0xFFFCD900),
                          size: 20,
                        ),
                        label: Text(
                          _isCapturing
                              ? 'Memverifikasi Wajah...'
                              : widget.buttonText,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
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
