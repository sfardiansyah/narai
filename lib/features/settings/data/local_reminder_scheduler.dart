import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminder.dart';

/// Schedules the reminder through the platform notification plugin.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channelId = 'review_reminder';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  Future<void> initialize() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;

    tzdata.initializeTimeZones();
    final local = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(local.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<void> cancel() async {
    if (_ready) await _plugin.cancelAll();
  }

  @override
  Future<bool> ensurePermission({bool request = false}) async {
    if (!_ready) return false;

    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return false;
      if ((await android.areNotificationsEnabled()) ?? false) return true;
      if (!request) return false;
      return (await android.requestNotificationsPermission()) ?? false;
    }

    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios == null) return false;
      if (request) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }

    return false;
  }

  @override
  Future<void> schedule(
    DateTime at, {
    required int dueCount,
    required bool daily,
  }) async {
    if (!_ready) return;

    final indonesian = PlatformDispatcher.instance.locale.languageCode == 'id';
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Review reminders',
        channelDescription: 'A reminder when cards are due',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      // Unique per day, so reminders on different days do not replace each other.
      id: at.month * 100 + at.day,
      title: indonesian ? 'Waktunya ulasan' : 'Time to review',
      body: indonesian
          ? '$dueCount kartu jatuh tempo.'
          : '$dueCount cards are due.',
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      // The plugin ignores the date of a repeating reminder.
      matchDateTimeComponents: daily ? DateTimeComponents.time : null,
    );
  }
}
