import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:permission_handler/permission_handler.dart';

import '../classes/constants.dart';
import '../database_management/shared_preferences_services.dart';
import '../localization/methods.dart';
import '../notifications/notification_service.dart';

class ReminderSettingsPage extends StatefulWidget {
  const ReminderSettingsPage({super.key});

  @override
  State<ReminderSettingsPage> createState() => _ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends State<ReminderSettingsPage> {
  bool _dailyEnabled = false;
  TimeOfDay _dailyTime = const TimeOfDay(hour: 20, minute: 0);
  Map<String, String> _diag = {};

  @override
  void initState() {
    super.initState();
    _load();
    _loadDiag();
  }

  void _load() {
    final enabled = sharedPrefs.getBool('daily_reminder_enabled');
    final timeStr = sharedPrefs.getString('daily_reminder_time') ?? '20:00';
    final parts = timeStr.split(':');
    setState(() {
      _dailyEnabled = enabled;
      _dailyTime = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 20,
        minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
      );
    });
  }

  Future<void> _loadDiag() async {
    try {
      final diag = await NotificationService.instance.diagnostics();
      if (mounted) {
        setState(() => _diag = diag);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _diag = {});
      }
    }
  }

  Future<void> _save() async {
    try {
      await sharedPrefs.setBool('daily_reminder_enabled', _dailyEnabled);
      final timeStr =
          '${_dailyTime.hour.toString().padLeft(2, '0')}:${_dailyTime.minute.toString().padLeft(2, '0')}';
      await sharedPrefs.setString('daily_reminder_time', timeStr);
      final scheduled =
          await NotificationService.instance.scheduleDailyReminder();
      await _loadDiag();
      if (mounted) {
        if (scheduled) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(getTranslated(context, 'Reminder set') ??
                    'Reminder set')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(getTranslated(context,
                      'Failed to schedule reminder. Check notification and alarm permissions.') ??
                  'Failed to schedule reminder. Check notification and alarm permissions.'),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(getTranslated(context,
                    'Failed to schedule reminder. Check notification and alarm permissions.') ??
                'Failed to schedule reminder. Check notification and alarm permissions.'),
          ),
        );
      }
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _dailyTime);
    if (picked != null) {
      setState(() => _dailyTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: blue3,
        title: Text(getTranslated(context, 'Reminder') ?? 'Reminder'),
      ),
      body: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title:
                  Text(getTranslated(context, 'Daily reminder') ?? 'Daily reminder'),
              subtitle: Text(getTranslated(context, 'Record transactions every day') ??
                  'Record transactions every day'),
              value: _dailyEnabled,
              onChanged: (v) => setState(() => _dailyEnabled = v),
            ),
            ListTile(
              title: Text(getTranslated(context, 'Time') ?? 'Time'),
              subtitle: Text(_dailyTime.format(context)),
              trailing: const Icon(Icons.access_time),
              onTap: _pickTime,
              enabled: _dailyEnabled,
            ),
            SizedBox(height: 24.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: Text(getTranslated(context, 'Save') ?? 'Save'),
              ),
            ),
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  await NotificationService.instance.showTestNotification();
                  await _loadDiag();
                },
                child: Text(getTranslated(context, 'Send test notification') ??
                    'Send test notification'),
              ),
            ),
            SizedBox(height: 8.h),
            if (_diag.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _diag.entries
                    .map((e) => Text('${e.key}: ${e.value}',
                        style: TextStyle(fontSize: 12.sp)))
                    .toList(),
              ),
            if (_diag.isNotEmpty &&
                (_diag['status izin alarm tepat waktu'] == null ||
                    _diag['status izin alarm tepat waktu'] !=
                        PermissionStatus.granted.toString()))
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 12.h),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () async {
                        final s = await Permission.scheduleExactAlarm.request();
                        if (s != PermissionStatus.granted) {
                          await openAppSettings();
                        }
                        await _loadDiag();
                        if (mounted) {
                          final status = _diag['status izin alarm tepat waktu'];
                          if (status == PermissionStatus.granted.toString()) {
                            await NotificationService.instance
                                .scheduleDailyReminder();
                            await _loadDiag();
                          }
                        }
                      },
                      child: Text(getTranslated(context, 'Allow exact alarm') ??
                          'Izinkan alarm tepat waktu'),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    getTranslated(context,
                            'Without this permission reminders may be delayed by several minutes.') ??
                        'Without this permission reminders may be delayed by several minutes.',
                    style: TextStyle(fontSize: 12.sp),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
