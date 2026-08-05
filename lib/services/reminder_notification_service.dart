import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/db/app_database.dart';
import '../data/repositories/reminder_repository.dart';
import '../data/repositories/providers.dart';

typedef NotificationTapCallback = void Function(String? payload);

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
  return ReminderNotificationService(ref);
});

class ReminderNotificationService {
  ReminderNotificationService(this._ref);

  final Ref _ref;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  NotificationTapCallback? onTap;

  static const _channelId = 'contract_beast_reminders';
  static const _channelName = '日程待办';

  /// 系统弹窗通知仅 Android / iOS；桌面端待办仍可用，但不排程系统通知。
  bool get _supportsSystemNotifications {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  Future<void> init({NotificationTapCallback? onNotificationTap}) async {
    onTap = onNotificationTap;
    if (!_supportsSystemNotifications) {
      debugPrint('local notifications skipped on this platform');
      return;
    }

    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
      } catch (_) {}

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      const initSettings = InitializationSettings(android: android, iOS: ios);

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (resp) {
          onTap?.call(resp.payload);
        },
      );

      if (Platform.isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: '宠物循环待办提醒',
            importance: Importance.high,
          ),
        );
      }

      _ready = true;
    } catch (e, st) {
      debugPrint('local notifications init failed: $e\n$st');
      _ready = false;
    }
  }

  Future<void> requestPermission() async {
    if (!_ready || !_supportsSystemNotifications) return;
    try {
      if (Platform.isAndroid) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      } else if (Platform.isIOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
    } catch (e) {
      debugPrint('requestPermission failed: $e');
    }
  }

  int _notifId(int reminderId) => 100000 + reminderId;

  Future<void> cancel(int reminderId) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _notifId(reminderId));
    } catch (e) {
      debugPrint('cancel notification failed: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('cancelAll failed: $e');
    }
  }

  Future<void> resyncAll() async {
    if (!_ready || !_supportsSystemNotifications) return;

    try {
      final repo = _ref.read(reminderRepositoryProvider);
      final pets = {
        for (final p in await _ref
            .read(petRepositoryProvider)
            .watchPets(includeArchived: true)
            .first)
          p.id: p,
      };
      final types = {
        for (final t in await _ref.read(eventRepositoryProvider).allTypes())
          t.code: t,
      };

      final enabled = await repo.allEnabled();
      final today = dateOnly(DateTime.now());

      for (final r in enabled) {
        await cancel(r.id);
        final due = dateOnly(r.nextDueDate);
        if (r.snoozeUntil != null && dateOnly(r.snoozeUntil!).isAfter(today)) {
          await _scheduleOnDay(r, dateOnly(r.snoozeUntil!), pets, types);
          continue;
        }
        if (due.isAfter(today)) {
          await _scheduleOnDay(r, due, pets, types);
        } else {
          await _scheduleOnDay(r, today, pets, types);
        }
      }
    } catch (e, st) {
      debugPrint('resyncAll failed: $e\n$st');
    }
  }

  Future<void> _scheduleOnDay(
    Reminder r,
    DateTime day,
    Map<int, Pet> pets,
    Map<String, EventType> types,
  ) async {
    var when = tz.TZDateTime(
      tz.local,
      day.year,
      day.month,
      day.day,
      r.remindHour,
      r.remindMinute,
    );
    final now = tz.TZDateTime.now(tz.local);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }

    final petName = pets[r.petId]?.name ?? '宠物';
    final typeName = types[r.eventTypeCode]?.name ?? r.eventTypeCode;
    final title = r.title?.trim().isNotEmpty == true
        ? r.title!.trim()
        : '$petName · $typeName';
    final body = dateOnly(r.nextDueDate).isBefore(dateOnly(DateTime.now()))
        ? '待办已逾期，请尽快完成或延期'
        : '每隔 ${r.intervalDays} 天的提醒到了';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: '宠物循环待办提醒',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.zonedSchedule(
        id: _notifId(r.id),
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'reminder:${r.id}',
      );
    } catch (e) {
      debugPrint('schedule notification failed: $e');
    }
  }
}
