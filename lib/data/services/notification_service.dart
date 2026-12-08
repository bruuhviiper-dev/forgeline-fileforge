import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
    _ready = true;
    await _scheduleDaily();
  }

  Future<void> _scheduleDaily() async {
    await _plugin.periodicallyShow(
      1,
      'FileForge',
      'Tap to keep your files organized',
      RepeatInterval.daily,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'fileforge_tips',
          'Tips & Reminders',
          channelDescription: 'Daily file management tips',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
