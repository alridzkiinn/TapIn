import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/app_icon.dart';

class AppTheme {
  AppTheme._();

  static const String _prefKey = 'theme_mode';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(ThemeMode.light);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'dark') {
        mode.value = ThemeMode.dark;
      } else if (saved == 'light') {
        mode.value = ThemeMode.light;
      }
    } catch (_) {
    }
  }

  static Future<void> setMode(ThemeMode newMode) async {
    mode.value = newMode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, newMode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {}
  }

  static Future<void> toggle() =>
      setMode(mode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.indigo,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
    );
  }
}

extension AppThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get appSurface => isDark ? const Color(0xFF252A3A) : Colors.white;

  Color tint(Color c) {
    if (!isDark) return c;
    final hsl = HSLColor.fromColor(c);
    final l = (0.09 + (1 - hsl.lightness) * 0.9).clamp(0.09, 0.45).toDouble();
    final s = (hsl.saturation * 0.6).clamp(0.0, 1.0).toDouble();
    return hsl.withLightness(l).withSaturation(s).toColor();
  }

  Color fg(Color c) {
    if (!isDark) return c;
    final hsl = HSLColor.fromColor(c);
    if (hsl.lightness >= 0.7) return c;
    return hsl.withLightness(0.72).toColor();
  }
}

class ThemeToggle extends StatelessWidget {
  final bool onColoredBar;
  const ThemeToggle({super.key, this.onColoredBar = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.mode,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;
        final cs = Theme.of(context).colorScheme;
        final tooltip = isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap';

        if (onColoredBar && MediaQuery.of(context).size.width < 600) {
          return IconButton(
            tooltip: tooltip,
            onPressed: () => AppTheme.toggle(),
            icon: AppIcon(isDark ? 'sun' : 'moon', color: Colors.white),
          );
        }

        final Color bg = onColoredBar
            ? Colors.white.withValues(alpha: 0.14)
            : cs.surfaceContainerHighest;
        final Color border =
            onColoredBar ? Colors.white.withValues(alpha: 0.35) : cs.outlineVariant;
        final Color iconOff = onColoredBar ? Colors.white70 : cs.onSurfaceVariant;

        return Tooltip(
          message: tooltip,
          child: Material(
            color: bg,
            shape: StadiumBorder(side: BorderSide(color: border)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => AppTheme.toggle(),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: onColoredBar ? 0 : 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      'sun',
                      size: 18,
                      color: isDark ? iconOff : Colors.amber.shade600,
                    ),
                    Switch(
                      value: isDark,
                      onChanged: (_) => AppTheme.toggle(),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    AppIcon(
                      'moon',
                      size: 18,
                      color: isDark ? Colors.indigo.shade200 : iconOff,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
