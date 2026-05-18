import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int dailyReminderId = 1001;
  static const int inactivityReminderId = 1002;
  static const int completionId = 1003;
  static const int welcomeId = 1004;
  static const int testId = 1099;

  bool _initialized = false;

  // ====== INITIALIZE ======
  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  // ====== ASK PERMISSION ======
  Future<bool> requestPermission() async {
    final notifStatus = await Permission.notification.request();
    return notifStatus.isGranted;
  }

  // ====== NOTIFICATION DETAILS ======
  NotificationDetails _details({String channel = 'daily_reminders'}) {
    String name;
    String desc;

    switch (channel) {
      case 'celebrations':
        name = 'Story Celebrations';
        desc = 'Celebration when a story is finished';
        break;
      case 'tips':
        name = 'App Tips';
        desc = 'Welcome and helpful tips';
        break;
      case 'inactivity':
        name = 'Reading Reminders';
        desc = 'Reminders to come back and read';
        break;
      default:
        name = 'Daily Reminders';
        desc = 'Daily reading reminders';
    }

    final androidDetails = AndroidNotificationDetails(
      channel,
      name,
      channelDescription: desc,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  // ====== INSTANT TEST NOTIFICATION ======
  Future<void> showTestNotification({
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.show(
      testId,
      title,
      body,
      _details(channel: 'tips'),
    );
  }

  // ====== WELCOME NOTIFICATION ======
  Future<void> showWelcomeNotification({
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.show(
      welcomeId,
      title,
      body,
      _details(channel: 'tips'),
    );
  }

  // ====== STORY COMPLETION ======
  Future<void> showStoryCompletionNotification({
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.show(
      completionId,
      title,
      body,
      _details(channel: 'celebrations'),
    );
  }

  // ====== SCHEDULE DAILY REMINDER ======
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await init();

    await _plugin.cancel(dailyReminderId);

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

    await _plugin.zonedSchedule(
      dailyReminderId,
      title,
      body,
      scheduled,
      _details(channel: 'daily_reminders'),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daily_reminder_enabled', true);
    await prefs.setInt('daily_reminder_hour', hour);
    await prefs.setInt('daily_reminder_minute', minute);
  }

  // ====== CANCEL DAILY REMINDER ======
  Future<void> cancelDailyReminder() async {
    await init();
    await _plugin.cancel(dailyReminderId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daily_reminder_enabled', false);
  }

  // ====== INACTIVITY REMINDER ======
  Future<void> scheduleInactivityReminder({
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.cancel(inactivityReminderId);

    final scheduled = tz.TZDateTime.now(tz.local).add(const Duration(days: 3));

    await _plugin.zonedSchedule(
      inactivityReminderId,
      title,
      body,
      scheduled,
      _details(channel: 'inactivity'),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // ====== TRACK ACTIVITY ======
  Future<void> recordActivity({
    required String inactivityTitle,
    required String inactivityBody,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        'last_activity_ms', DateTime.now().millisecondsSinceEpoch);

    if (prefs.getBool('daily_reminder_enabled') == true) {
      await scheduleInactivityReminder(
        title: inactivityTitle,
        body: inactivityBody,
      );
    }
  }

  // ====== CANCEL ALL ======
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daily_reminder_enabled', false);
  }

  // ====== GET CURRENT SETTINGS ======
  Future<Map<String, dynamic>> getSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'enabled': prefs.getBool('daily_reminder_enabled') ?? false,
      'hour': prefs.getInt('daily_reminder_hour') ?? 20,
      'minute': prefs.getInt('daily_reminder_minute') ?? 0,
    };
  }
}