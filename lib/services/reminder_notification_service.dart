import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants/app_constants.dart';
import '../core/dicts/timezone_options.dart';
import '../data/db/app_database.dart';
import '../data/repositories/providers.dart';
import '../data/repositories/reminder_repository.dart';
import 'reminder_schedule_plan.dart';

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
    try {
      await applyTimeZoneFromSettings();
    } catch (e) {
      debugPrint('timezone bootstrap failed: $e');
      applyTimeZone(TimezoneOptions.defaultId);
    }

    if (!_supportsSystemNotifications) {
      debugPrint('local notifications skipped on this platform');
      return;
    }

    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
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
        await androidPlugin?.requestExactAlarmsPermission();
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

  /// 不依赖原生时区插件（避免 AGP/Kotlin 冲突）。
  /// [locationName] 为 IANA id；无效时回退 Asia/Shanghai。
  bool applyTimeZone(String? locationName) {
    tzdata.initializeTimeZones();
    final id = TimezoneOptions.resolve(locationName);
    try {
      tz.setLocalLocation(tz.getLocation(id));
      debugPrint('notification timezone=$id');
      return true;
    } catch (e) {
      debugPrint('timezone $id failed: $e, fallback ${TimezoneOptions.defaultId}');
      try {
        tz.setLocalLocation(tz.getLocation(TimezoneOptions.defaultId));
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  Future<void> applyTimeZoneFromSettings() async {
    final id = await _ref.read(settingsRepositoryProvider).get(
          AppConstants.settingTimezone,
          fallback: TimezoneOptions.defaultId,
        );
    applyTimeZone(id);
  }

  /// 切换时区并立刻按新时区重排待办通知。
  Future<void> setTimeZoneAndResync(String locationName) async {
    final id = TimezoneOptions.resolve(locationName);
    await _ref
        .read(settingsRepositoryProvider)
        .set(AppConstants.settingTimezone, id);
    applyTimeZone(id);
    await resyncAll();
  }

  Future<void> requestPermission() async {
    if (!_ready || !_supportsSystemNotifications) return;
    try {
      if (Platform.isAndroid) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await android?.requestNotificationsPermission();
        await android?.requestExactAlarmsPermission();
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

  Future<AndroidScheduleMode> _androidMode() async {
    if (!Platform.isAndroid) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await android?.canScheduleExactNotifications() ?? false;
      if (canExact) return AndroidScheduleMode.exactAllowWhileIdle;
      debugPrint('exact alarms unavailable → inexactAllowWhileIdle');
      return AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  Future<void> resyncAll() async {
    if (!_ready || !_supportsSystemNotifications) {
      debugPrint(
        'resyncAll skipped: ready=$_ready support=$_supportsSystemNotifications',
      );
      return;
    }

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
      final mode = await _androidMode();

      // 先清空，避免旧排程（含错误的立即/短延迟）残留。
      await cancelAll();

      for (final r in enabled) {
        await _scheduleReminder(r, pets, types, mode);
      }
      debugPrint('resyncAll scheduled ${enabled.length} reminder(s)');
    } catch (e, st) {
      debugPrint('resyncAll failed: $e\n$st');
    }
  }

  Future<void> _scheduleReminder(
    Reminder r,
    Map<int, Pet> pets,
    Map<String, EventType> types,
    AndroidScheduleMode mode,
  ) async {
    final plan = planReminderNotification(r);
    final when = tz.TZDateTime(
      tz.local,
      plan.fireAt.year,
      plan.fireAt.month,
      plan.fireAt.day,
      plan.fireAt.hour,
      plan.fireAt.minute,
    );

    // 二次校验：绝不向系统提交已过去的时间（会立即弹出）。
    final now = tz.TZDateTime.now(tz.local);
    var safeWhen = when;
    while (!safeWhen.isAfter(now)) {
      safeWhen = safeWhen.add(const Duration(days: 1));
    }

    final today = dateOnly(DateTime.now());
    final petName = pets[r.petId]?.name ?? '宠物';
    final typeName = types[r.eventTypeCode]?.name ?? r.eventTypeCode;
    final title = r.title?.trim().isNotEmpty == true
        ? r.title!.trim()
        : '$petName · $typeName';
    final intervalLabel = r.intervalDays < 1
        ? '一次性提醒'
        : '每隔 ${r.intervalDays} 天的提醒';
    final body = dateOnly(r.nextDueDate).isBefore(today)
        ? '待办已逾期，请尽快完成或延期'
        : (r.snoozeUntil != null && dateOnly(r.snoozeUntil!).isAfter(today)
            ? '延期提醒到了'
            : '$intervalLabel到了');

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
        scheduledDate: safeWhen,
        notificationDetails: details,
        androidScheduleMode: mode,
        payload: 'reminder:${r.id}',
        matchDateTimeComponents:
            plan.repeatDaily ? DateTimeComponents.time : null,
      );
      debugPrint(
        'scheduled reminder#${r.id} at $safeWhen '
        'repeatDaily=${plan.repeatDaily} mode=$mode',
      );
    } catch (e) {
      debugPrint('schedule reminder#${r.id} failed ($mode): $e');
      if (mode == AndroidScheduleMode.exactAllowWhileIdle) {
        try {
          await _plugin.zonedSchedule(
            id: _notifId(r.id),
            title: title,
            body: body,
            scheduledDate: safeWhen,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: 'reminder:${r.id}',
            matchDateTimeComponents:
                plan.repeatDaily ? DateTimeComponents.time : null,
          );
          debugPrint(
            'scheduled reminder#${r.id} (inexact fallback) at $safeWhen',
          );
        } catch (e2) {
          debugPrint('schedule notification failed: $e2');
        }
      }
    }
  }
}
