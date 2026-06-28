import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/alarm_settings.dart';
import '../services/alarm_scheduler.dart';
import 'alarm_screen.dart';

/// Main screen: pick the alarm time, the number of squats, and arm the alarm.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.scheduler});

  final AlarmScheduler scheduler;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AlarmSettings _settings = AlarmSettings();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await AlarmSettings.load();
    if (mounted) {
      setState(() {
        _settings = s;
        _loaded = true;
      });
    }
  }

  Future<void> _persistAndSchedule() async {
    await _settings.save();
    await widget.scheduler.schedule(_settings);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _settings.hour, minute: _settings.minute),
    );
    if (picked == null) return;
    setState(() => _settings =
        _settings.copyWith(hour: picked.hour, minute: picked.minute));
    if (_settings.enabled) await _persistAndSchedule();
  }

  Future<void> _toggleEnabled(bool value) async {
    if (value) {
      await _ensurePermissions();
    }
    setState(() => _settings = _settings.copyWith(enabled: value));
    await _persistAndSchedule();
  }

  Future<void> _ensurePermissions() async {
    await [
      Permission.camera,
      Permission.notification,
      Permission.scheduleExactAlarm,
    ].request();
  }

  void _setReps(int delta) {
    final next = (_settings.targetReps + delta).clamp(1, 100);
    setState(() => _settings = _settings.copyWith(targetReps: next));
    if (_settings.enabled) _persistAndSchedule();
  }

  Future<void> _testNow() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlarmScreen(
          targetReps: _settings.targetReps,
          spotifyUri: _settings.spotifyUri,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Squat Alarm 💪')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickTime,
              child: Text(
                _settings.formattedTime,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 72, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(onPressed: _pickTime, child: const Text('Change time')),
            const SizedBox(height: 24),
            SwitchListTile(
              title: const Text('Alarm enabled'),
              subtitle: Text(_settings.enabled
                  ? 'Rings daily at ${_settings.formattedTime}'
                  : 'Off'),
              value: _settings.enabled,
              activeColor: const Color(0xFF1DB954),
              onChanged: _toggleEnabled,
            ),
            const Divider(),
            ListTile(
              title: const Text('Squats to turn it off'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _setReps(-1),
                  ),
                  Text('${_settings.targetReps}',
                      style: const TextStyle(fontSize: 22)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => _setReps(1),
                  ),
                ],
              ),
            ),
            const Divider(),
            const Spacer(),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1DB954),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _testNow,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Test now', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
