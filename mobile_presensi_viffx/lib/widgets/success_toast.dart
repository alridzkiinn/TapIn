import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

class FadingSuccessToast extends StatefulWidget {
  final String message;
  final VoidCallback onDismissed;

  const FadingSuccessToast({
    super.key,
    required this.message,
    required this.onDismissed,
  });

  @override
  State<FadingSuccessToast> createState() => FadingSuccessToastState();
}

class FadingSuccessToastState extends State<FadingSuccessToast>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _opacityAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    _opacityAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 12,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 58,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
    ]).animate(_animController);

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.15, curve: Curves.easeOutBack),
    ));

    _animController.forward().then((_) {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 52,
      left: 18,
      right: 18,
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, child) {
            return Opacity(
              opacity: _opacityAnim.value.clamp(0.0, 1.0),
              child: SlideTransition(
                position: _slideAnim,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  decoration: BoxDecoration(
                    color: const Color(0xFF001E6C),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF16A34A), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFF16A34A),
                          shape: BoxShape.circle,
                        ),
                        child: const AppIcon.duotone(
                          SolarIconsBoldDuotone.checkCircle,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.message,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

OverlayEntry? _activeToastEntry;

void tampilkanToastSukses(BuildContext context, String message) {
  try {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    _activeToastEntry?.remove();
    _activeToastEntry = null;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => FadingSuccessToast(
        message: message,
        onDismissed: () {
          if (_activeToastEntry == entry) {
            entry.remove();
            _activeToastEntry = null;
          }
        },
      ),
    );
    _activeToastEntry = entry;
    overlay.insert(entry);
  } catch (_) {}
}

void tampilkanPopupSuksesBiometrik(BuildContext context) {
  tampilkanToastSukses(
    context,
    'Wajah berhasil di daftarkan, sekarang Anda bisa melakukan kegiatan presensi baik masuk maupun keluar',
  );
}

Future<void> showAutoCloseSuccessPopup(BuildContext context, String pesan) async {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (popupCtx) {
      Future.delayed(const Duration(seconds: 2), () {
        if (popupCtx.mounted && Navigator.canPop(popupCtx)) {
          Navigator.pop(popupCtx);
        }
      });

      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.green.shade400, width: 1.5),
        ),
        backgroundColor: popupCtx.appSurface,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: popupCtx.tint(Colors.green.shade50),
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(
                    'check-circle',
                    size: 40,
                    color: popupCtx.fg(Colors.green.shade700),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Berhasil!',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: popupCtx.fg(Colors.green.shade700),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  pesan,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<void> tampilkanPopupSuksesOtomatis(BuildContext context, String pesan) =>
    showAutoCloseSuccessPopup(context, pesan);
