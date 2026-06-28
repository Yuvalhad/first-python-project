import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/alarm_settings.dart';

/// Schedules the alarm as a high-priority, full-screen notification so it can
/// wake the device and launch the squat screen at the chosen time.
///
/// Platform notes:
///  * Android uses a full-screen intent + exact alarm to pop the alarm even
///    when the device is locked (requires the SCHEDULE_EXACT_ALARM and
///    USE_FULL_SCREEN_INTENT permissions declared in the manifest).
///  * iOS delivers a time-sensitive notification; tapping it opens the app on
///    the alarm screen. (iOS does not allow arbitrary background launch, so on
///    iOS the user taps the notification to start the squats.)
class AlarmScheduler {
  AlarmScheduler(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  /// Payload used to route the app to the alarm screen on launch/tap.
  static const String alarmPayload = 'squat-alarm';
  static const int _alarmId = 1001;

  static const _androidDetails = AndroidNotificationDetails(
    'squat_alarm_channel',
    'Squat Alarm',
    channelDescription: 'The alarm that only stops once you do your squats.',
    importance: Importance.max,
    priority: Priority.high,
    fullScreenIntent: true,
    category: AndroidNotificationCategory.alarm,
    audioAttributesUsage: AudioAttributesUsage.alarm,
    ongoing: true,
    autoCancel: false,
  );

  static const _details = NotificationDetails(
    android: _androidDetails,
    iOS: DarwinNotificationDetails(
      interruptionLevel: InterruptionLevel.timeSensitive,
      presentSound: true,
      presentAlert: true,
    ),
  );

  Future<void> schedule(AlarmSettings settings) async {
    await cancel();
    if (!settings.enabled) return;

    await _plugin.zonedSchedule(
      _alarmId,
      'Time to wake up! ⏰',
      'Do ${settings.targetReps} squats to turn off the music.',
      _nextInstanceOf(settings.hour, settings.minute),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // Repeat daily.
      payload: alarmPayload,
    );
  }

  Future<void> cancel() => _plugin.cancel(_alarmId);

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
