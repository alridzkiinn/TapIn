import 'package:flutter/material.dart';
import 'screens/intro_screen.dart';
import 'screens/login_screen.dart';
import 'services/reminder_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppTheme.load();
  try {
    await ReminderService.instance.initialize();
  } catch (_) {}
  runApp(const PresensiViffxApp());
}

class PresensiViffxApp extends StatelessWidget {
  const PresensiViffxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.mode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'TapIn',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: MediaQuery.textScalerOf(context).clamp(
                  minScaleFactor: 0.85,
                  maxScaleFactor: 1.08,
                ),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: IntroScreen.perluTampil ? const IntroScreen() : const LoginScreen(),
        );
      },
    );
  }
}