import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../database_management/shared_preferences_services.dart';
import '../localization/app_localization.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    try {
      final localTz = await _getLocalTimeZone();
      tz.setLocalLocation(tz.getLocation(localTz));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.UTC);
      } catch (_) {}
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    if (Platform.isAndroid) {
      await Permission.notification.request();
      if (await Permission.scheduleExactAlarm.isDenied) {
        await Permission.scheduleExactAlarm.request();
      }
    }

    await AndroidAlarmManager.initialize();
  }

  Future<String> _getLocalTimeZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      final identifier = info.identifier;
      if (identifier.isNotEmpty) {
        return identifier;
      }
    } catch (_) {}
    try {
      tz.setLocalLocation(tz.UTC);
    } catch (_) {}
    return tz.UTC.name;
  }

  Future<bool> scheduleDailyReminder() async {
    await cancelDailyReminder();
    final enabled = sharedPrefs.getBool('daily_reminder_enabled');
    if (!enabled) return false;
    final timeStr = sharedPrefs.getString('daily_reminder_time') ?? '20:00';
    final parts = timeStr.split(':');
    final hour = int.tryParse(parts[0]) ?? 20;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    try {
      await _plugin.zonedSchedule(
        1001,
        'Mizanaa',
        (await AppLocalization.trFor(sharedPrefs.getString('languageCode') ?? 'en', 'Record your expenses today!')) == 'Record your expenses today!' && (sharedPrefs.getString('languageCode') ?? 'en') != 'en'
            ? (await AppLocalization.trFor(sharedPrefs.getString('languageCode') ?? 'en', 'Record your expenses today!'))
            : await AppLocalization.trFor(sharedPrefs.getString('languageCode') ?? 'en', 'Record your expenses today!'),
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Daily Reminder',
            channelDescription: 'Pengingat harian mencatat transaksi',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } on Exception catch (error) {
      debugPrint('scheduleDailyReminder exact failed: $error');
      try {
        await _plugin.zonedSchedule(
          1001,
          'Mizanaa',
          await AppLocalization.trFor(sharedPrefs.getString('languageCode') ?? 'en', 'Record your expenses today!'),
          scheduled,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'daily_reminder',
              'Daily Reminder',
              channelDescription: 'Pengingat harian mencatat transaksi',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
        debugPrint('scheduleDailyReminder inexactAllowWhileIdle used');
        return true;
      } catch (error2) {
        debugPrint('scheduleDailyReminder inexact failed: $error2');
        return false;
      }
    }
  }

  Future<void> cancelDailyReminder() async {
    await _plugin.cancel(1001);
  }

  Future<void> showBudgetAlert(String title, String body) async {
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_alert',
          'Budget Alert',
          channelDescription: 'Peringatan anggaran',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<void> showWeeklySummary(String body) async {
    await _plugin.show(
      2002,
      await AppLocalization.trFor(sharedPrefs.getString('languageCode') ?? 'en', 'Weekly summary'),
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'weekly_summary',
          'Weekly Summary',
          channelDescription: 'Ringkasan 7 hari terakhir',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> showTestNotification() async {
    await _plugin.show(
      3003,
      'Mizanaa',
      'Notifikasi uji berhasil',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Daily Reminder',
          channelDescription: 'Pengingat harian mencatat transaksi',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<Map<String, String>> diagnostics() async {
    final result = <String, String>{};
    try {
      final status = await Permission.notification.status;
      result['status izin notifikasi'] = status.toString();
    } catch (error) {
      result['status izin notifikasi'] = 'tidak diketahui';
    }
    try {
      final status = await Permission.scheduleExactAlarm.status;
      result['status izin alarm tepat waktu'] = status.toString();
    } catch (error) {
      result['status izin alarm tepat waktu'] = 'tidak diketahui';
    }
    try {
      result['tz.local.name'] = tz.local.name;
    } catch (error) {
      result['tz.local.name'] = 'tidak diketahui';
    }
    try {
      final pending = await _plugin.pendingNotificationRequests();
      result['jumlah pending'] = pending.length.toString();
    } catch (error) {
      result['jumlah pending'] = 'tidak diketahui';
    }
    return result;
  }
}
