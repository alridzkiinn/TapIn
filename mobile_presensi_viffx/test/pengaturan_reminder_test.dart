import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_presensi_viffx/screens/karyawan/dialogs/pengaturan_sheet.dart';
import 'package:mobile_presensi_viffx/services/reminder_service.dart';
import 'package:mobile_presensi_viffx/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ReminderService computes reminder time accurately', () {
    final t1 = ReminderService.computeReminderTime('08:30:00', 15);
    expect(ReminderService.formatTimeWib(t1), '08:15 WIB');

    final t2 = ReminderService.computeReminderTime('08:00', 30);
    expect(ReminderService.formatTimeWib(t2), '07:30 WIB');
  });

  test('ReminderService loads default and saves preferences per karyawan', () async {
    final initial = await ReminderService.instance.loadPreference(42);
    expect(initial.isEnabled, isFalse);
    expect(initial.minutesBefore, 15);

    await ReminderService.instance.savePreference(
      idKaryawan: 42,
      isEnabled: true,
      minutesBefore: 25,
    );

    final updated = await ReminderService.instance.loadPreference(42);
    expect(updated.isEnabled, isTrue);
    expect(updated.minutesBefore, 25);

    final otherUser = await ReminderService.instance.loadPreference(99);
    expect(otherUser.isEnabled, isFalse);
    expect(otherUser.minutesBefore, 15);
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets(
      'PengaturanSheet renders without overflow on 360dp width (${brightness.name})',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final theme =
            brightness == Brightness.dark ? AppTheme.dark : AppTheme.light;

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: PengaturanSheet(
                  idKaryawan: 7,
                  jamMasukKantor: '08:30:00',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pengaturan Aplikasi'), findsOneWidget);
        expect(find.text('Aktifkan Pengingat Presensi'), findsOneWidget);
        for (final m in [5, 10, 15, 20, 25, 30]) {
          expect(find.text('$m Menit'), findsOneWidget);
        }
        expect(find.text('08:30 WIB • Senin - Jumat'), findsOneWidget);
        expect(find.text('Nonaktif • 08:15 WIB'), findsOneWidget);
        expect(find.text('Tes Notifikasi'), findsOneWidget);
        expect(find.text('Simpan Pengaturan'), findsOneWidget);

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(find.text('08:15 WIB (-15 mnt)'), findsOneWidget);

        await tester.tap(find.text('10 Menit'));
        await tester.pumpAndSettle();
        expect(find.text('08:20 WIB (-10 mnt)'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  }
}
