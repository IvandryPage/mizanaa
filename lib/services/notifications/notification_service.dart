import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/localization/app_localization.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  static VoidCallback? onRecurringNotificationTap;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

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
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == 'recurring') {
          onRecurringNotificationTap?.call();
        }
      },
    );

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
        (await AppLocalization.trFor(
                      sharedPrefs.getString('languageCode') ?? 'en',
                      'Record your expenses today!',
                    )) ==
                    'Record your expenses today!' &&
                (sharedPrefs.getString('languageCode') ?? 'en') != 'en'
            ? (await AppLocalization.trFor(
                sharedPrefs.getString('languageCode') ?? 'en',
                'Record your expenses today!',
              ))
            : await AppLocalization.trFor(
                sharedPrefs.getString('languageCode') ?? 'en',
                'Record your expenses today!',
              ),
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
          await AppLocalization.trFor(
            sharedPrefs.getString('languageCode') ?? 'en',
            'Record your expenses today!',
          ),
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

  Future<void> scheduleRecurringReminder({
    required int id,
    required DateTime scheduledAt,
  }) async {
    final scheduled = tz.TZDateTime.from(scheduledAt, tz.local);
    final body = await AppLocalization.trFor(
      sharedPrefs.getString('languageCode') ?? 'en',
      'A recurring transaction is due. Open Mizanaa to review.',
    );
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'recurring_transaction',
        'Recurring transactions',
        channelDescription: 'Pengingat transaksi terjadwal',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    try {
      await _plugin.zonedSchedule(
        id,
        'Mizanaa',
        body,
        scheduled,
        details,
        payload: 'recurring',
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } on Exception catch (error) {
      debugPrint('scheduleRecurringReminder exact failed: $error');
      await _plugin.zonedSchedule(
        id,
        'Mizanaa',
        body,
        scheduled,
        details,
        payload: 'recurring',
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> cancelRecurringReminder(int id) => _plugin.cancel(id);

  Future<void> showWeeklySummary(String body) async {
    await _plugin.show(
      2002,
      await AppLocalization.trFor(
        sharedPrefs.getString('languageCode') ?? 'en',
        'Weekly summary',
      ),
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
}
