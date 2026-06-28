import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// User-configurable alarm settings, persisted across app restarts.
class AlarmSettings {
  AlarmSettings({
    this.hour = 7,
    this.minute = 0,
    this.targetReps = 15,
    this.enabled = false,
    this.spotifyUri = 'spotify:playlist:37i9dQZF1DXcBWIGoYBM5M',
  });

  final int hour;
  final int minute;
  final int targetReps;
  final bool enabled;

  /// Spotify URI to wake up to (playlist / album / track).
  final String spotifyUri;

  AlarmSettings copyWith({
    int? hour,
    int? minute,
    int? targetReps,
    bool? enabled,
    String? spotifyUri,
  }) {
    return AlarmSettings(
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      targetReps: targetReps ?? this.targetReps,
      enabled: enabled ?? this.enabled,
      spotifyUri: spotifyUri ?? this.spotifyUri,
    );
  }

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'hour': hour,
        'minute': minute,
        'targetReps': targetReps,
        'enabled': enabled,
        'spotifyUri': spotifyUri,
      };

  factory AlarmSettings.fromJson(Map<String, dynamic> json) => AlarmSettings(
        hour: json['hour'] as int? ?? 7,
        minute: json['minute'] as int? ?? 0,
        targetReps: json['targetReps'] as int? ?? 15,
        enabled: json['enabled'] as bool? ?? false,
        spotifyUri: json['spotifyUri'] as String? ??
            'spotify:playlist:37i9dQZF1DXcBWIGoYBM5M',
      );

  static const _prefsKey = 'alarm_settings';

  static Future<AlarmSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return AlarmSettings();
    try {
      return AlarmSettings.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AlarmSettings();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(toJson()));
  }
}
