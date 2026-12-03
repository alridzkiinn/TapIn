import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'login_screen.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  static const bool tampilkanDiSemuaPlatform = false;

  static bool get perluTampil {
    if (tampilkanDiSemuaPlatform) return true;
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  static const String _videoAsset = 'assets/video/intro.mp4';

  late final VideoPlayerController _controller;
  Timer? _timerCadangan;
  bool _sudahPindah = false;
  bool _tampilkanLewati = false;

  @override
  void initState() {
    super.initState();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _controller = VideoPlayerController.asset(
      _videoAsset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _mulaiVideo();

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _tampilkanLewati = true);
    });
  }

  Future<void> _mulaiVideo() async {
    try {
      await _controller.initialize();
      await _controller.setVolume(1.0);
      await _controller.setLooping(false);
      _controller.addListener(_pantauVideo);

      if (!mounted) return;
      setState(() {});
      await _controller.play();

      _timerCadangan = Timer(
        _controller.value.duration + const Duration(seconds: 3),
        _keLogin,
      );
    } catch (_) {
      _keLogin();
    }
  }

  void _pantauVideo() {
    final v = _controller.value;
    if (v.hasError) {
      _keLogin();
      return;
    }
    if (!v.isInitialized) return;
    final selesai = v.isCompleted ||
        (v.duration > Duration.zero &&
            v.position >= v.duration - const Duration(milliseconds: 80));
    if (selesai) _keLogin();
  }

  void _keLogin() {
    if (_sudahPindah || !mounted) return;
    _sudahPindah = true;
    _timerCadangan?.cancel();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timerCadangan?.cancel();
    _controller.removeListener(_pantauVideo);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final siap = _controller.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (siap)
            FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: _controller.value.size.width,
                height: _controller.value.size.height,
                child: VideoPlayer(_controller),
              ),
            ),

          Positioned(
            right: 20,
            bottom: 24,
            child: SafeArea(
              child: AnimatedOpacity(
                opacity: _tampilkanLewati ? 1 : 0,
                duration: const Duration(milliseconds: 400),
                child: IgnorePointer(
                  ignoring: !_tampilkanLewati,
                  child: TextButton(
                    onPressed: _keLogin,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                      backgroundColor: Colors.white12,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Lewati', style: TextStyle(fontSize: 13)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}