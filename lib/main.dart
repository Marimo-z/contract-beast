import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'services/reminder_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('zh_CN');

  final container = ProviderContainer();
  final notif = container.read(reminderNotificationServiceProvider);
  try {
    await notif.init(
      onNotificationTap: (payload) {
        final ctx = rootNavigatorKey.currentContext;
        if (ctx == null) return;
        GoRouter.of(ctx).go('/schedule');
      },
    );
    await notif.resyncAll();
  } catch (e, st) {
    debugPrint('notification bootstrap skipped: $e\n$st');
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const ContractBeastApp(),
    ),
  );
}
