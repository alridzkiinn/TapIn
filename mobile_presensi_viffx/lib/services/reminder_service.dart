import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class ReminderPreference {
  final bool isEnabled;
  final int minutesBefore;

  const ReminderPreference({
    required this.isEnabled,
    required this.minutesBefore,
  });
}

class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  static const List<int> minuteOptions = [5, 10, 15, 20, 25, 30];
  static const int defaultMinutesBefore = 15;

  static const String _channelId = 'tapin_presensi_reminder';
  static const String _channelName = 'Pengingat Presensi TapIn';
  static const String _channelDescription =
      'Notifikasi pengingat otomatis sebelum jam masuk kantor dimulai.';

  static const String notificationTitle = 'Pengingat Presensi TapIn';
  static const int _testNotificationId = 1099;
  static const int _weekdayBaseId = 1000;

  static String buildNotificationBody(int minutesBefore) {
    return 'Yuk segera lakukan presensi, jam kantor akan dimulai $minutesBefore menit lagi. '
        'Jangan sampai terlewat melebihi jam kantor yang sudah ditetapkan :)';
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  tz.Location? _jakartaLocation;

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String _enabledKey(dynamic idKaryawan) =>
      'reminder_enabled_${idKaryawan?.toString() ?? 'default'}';

  String _minutesKey(dynamic idKaryawan) =>
      'reminder_minutes_${idKaryawan?.toString() ?? 'default'}';

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    _jakartaLocation = tz.getLocation('Asia/Jakarta');
    tz.setLocalLocation(_jakartaLocation!);

    if (_isMobilePlatform) {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(settings: initSettings);
    }

    _initialized = true;
  }

  Future<ReminderPreference> loadPreference(dynamic idKaryawan) async {
    final prefs = await SharedPreferences.getInstance();
    final isEnabled = prefs.getBool(_enabledKey(idKaryawan)) ?? false;
    final rawMinutes =
        prefs.getInt(_minutesKey(idKaryawan)) ?? defaultMinutesBefore;
    final minutesBefore =
        minuteOptions.contains(rawMinutes) ? rawMinutes : defaultMinutesBefore;
    return ReminderPreference(
      isEnabled: isEnabled,
      minutesBefore: minutesBefore,
    );
  }

  Future<void> savePreference({
    required dynamic idKaryawan,
    required bool isEnabled,
    required int minutesBefore,
  }) async {
    final normalizedMinutes =
        minuteOptions.contains(minutesBefore) ? minutesBefore : defaultMinutesBefore;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey(idKaryawan), isEnabled);
    await prefs.setInt(_minutesKey(idKaryawan), normalizedMinutes);
  }

  static TimeOfDay parseOfficeStartTime(String jamMasukKantor) {
    final parts = jamMasukKantor.trim().split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) : null;

    if (hour == null || minute == null || hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return const TimeOfDay(hour: 8, minute: 30);
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  static TimeOfDay computeReminderTime(
    String jamMasukKantor,
    int minutesBefore,
  ) {
    final officeTime = parseOfficeStartTime(jamMasukKantor);
    final baseDate = DateTime(2026, 1, 5, officeTime.hour, officeTime.minute);
    final reminderDate = baseDate.subtract(Duration(minutes: minutesBefore));
    return TimeOfDay(hour: reminderDate.hour, minute: reminderDate.minute);
  }

  static String formatTimeWib(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm WIB';
  }

  NotificationDetails _buildNotificationDetails(int minutesBefore) {
    final body = buildNotificationBody(minutesBefore);
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: notificationTitle,
      ),
      color: const Color(0xFF0A2463),
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
  }

  Future<bool> _requestNotificationPermission() async {
    if (!_isMobilePlatform) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidPlugin?.requestNotificationsPermission();
      return granted ?? true;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? true;
    }

    return true;
  }

  Future<void> cancelOfficeReminders() async {
    await initialize();
    if (!_isMobilePlatform) return;

    for (int weekday = DateTime.monday; weekday <= DateTime.friday; weekday++) {
      await _plugin.cancel(id: _weekdayBaseId + weekday);
    }
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime(
    int weekday,
    int hour,
    int minute,
    tz.Location location,
  ) {
    final now = tz.TZDateTime.now(location);
    var scheduled = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<bool> scheduleOfficeReminder({
    required String jamMasukKantor,
    required bool isEnabled,
    required int minutesBefore,
  }) async {
    await initialize();

    if (!isEnabled) {
      await cancelOfficeReminders();
      return true;
    }

    if (!_isMobilePlatform) return false;

    final granted = await _requestNotificationPermission();
    if (!granted) {
      await cancelOfficeReminders();
      return false;
    }

    await cancelOfficeReminders();

    final officeTime = parseOfficeStartTime(jamMasukKantor);
    final baseDate = DateTime(2026, 1, 5, officeTime.hour, officeTime.minute);
    final reminderDate = baseDate.subtract(Duration(minutes: minutesBefore));
    final dayShift = reminderDate.day - baseDate.day;

    final location = _jakartaLocation ?? tz.getLocation('Asia/Jakarta');
    final details = _buildNotificationDetails(minutesBefore);
    final body = buildNotificationBody(minutesBefore);

    for (int weekday = DateTime.monday; weekday <= DateTime.friday; weekday++) {
      int targetWeekday = weekday + dayShift;
      if (targetWeekday < DateTime.monday) {
        targetWeekday += 7;
      } else if (targetWeekday > DateTime.sunday) {
        targetWeekday -= 7;
      }

      final scheduledDate = _nextInstanceOfWeekdayTime(
        targetWeekday,
        reminderDate.hour,
        reminderDate.minute,
        location,
      );

      await _plugin.zonedSchedule(
        id: _weekdayBaseId + weekday,
        title: notificationTitle,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }

    return true;
  }

  Future<void> syncSavedReminder({
    required dynamic idKaryawan,
    required String jamMasukKantor,
  }) async {
    try {
      final pref = await loadPreference(idKaryawan);
      await scheduleOfficeReminder(
        jamMasukKantor: jamMasukKantor,
        isEnabled: pref.isEnabled,
        minutesBefore: pref.minutesBefore,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal menyinkronkan jadwal pengingat presensi: $e');
      }
    }
  }

  Future<bool> showTestNotification(int minutesBefore) async {
    await initialize();
    if (!_isMobilePlatform) return false;

    final granted = await _requestNotificationPermission();
    if (!granted) return false;

    final normalizedMinutes =
        minuteOptions.contains(minutesBefore) ? minutesBefore : defaultMinutesBefore;

    await _plugin.show(
      id: _testNotificationId,
      title: notificationTitle,
      body: buildNotificationBody(normalizedMinutes),
      notificationDetails: _buildNotificationDetails(normalizedMinutes),
    );
    return true;
  }
}
