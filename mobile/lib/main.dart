import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models/alarm_settings.dart';
import 'screens/alarm_screen.dart';
import 'screens/home_screen.dart';
import 'services/alarm_scheduler.dart';

final _notifications = FlutterLocalNotificationsPlugin();
final _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));

  await _initNotifications();

  // If the app was launched by tapping the alarm notification, go straight to
  // the squat screen.
  final launchDetails =
      await _notifications.getNotificationAppLaunchDetails();
  final launchedFromAlarm = launchDetails?.didNotificationLaunchApp == true &&
      launchDetails?.notificationResponse?.payload ==
          AlarmScheduler.alarmPayload;

  runApp(SquatAlarmApp(launchedFromAlarm: launchedFromAlarm));
}

Future<void> _initNotifications() async {
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const ios = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestSoundPermission: true,
  );
  await _notifications.initialize(
    const InitializationSettings(android: android, iOS: ios),
    onDidReceiveNotificationResponse: (response) {
      if (response.payload == AlarmScheduler.alarmPayload) {
        _openAlarm();
      }
    },
  );
}

Future<void> _openAlarm() async {
  final settings = await AlarmSettings.load();
  _navigatorKey.currentState?.push(
    MaterialPageRoute(
      builder: (_) => AlarmScreen(
        targetReps: settings.targetReps,
        spotifyUri: settings.spotifyUri,
      ),
    ),
  );
}

class SquatAlarmApp extends StatelessWidget {
  const SquatAlarmApp({super.key, this.launchedFromAlarm = false});

  final bool launchedFromAlarm;

  @override
  Widget build(BuildContext context) {
    final scheduler = AlarmScheduler(_notifications);

    if (launchedFromAlarm) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openAlarm());
    }

    return MaterialApp(
      title: 'Squat Alarm',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1DB954),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: HomeScreen(scheduler: scheduler),
    );
  }
}
