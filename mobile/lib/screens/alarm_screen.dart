import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config.dart';
import '../services/input_image_converter.dart';
import '../services/spotify_service.dart';
import '../services/squat_detector.dart';
import '../widgets/pose_painter.dart';

/// The "alarm is ringing" screen. Plays music and won't stop until the user
/// completes [targetReps] squats, counted live from the front camera.
class AlarmScreen extends StatefulWidget {
  const AlarmScreen({
    super.key,
    required this.targetReps,
    required this.spotifyUri,
  });

  final int targetReps;
  final String spotifyUri;

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  final SquatDetector _squats = SquatDetector();
  final PoseDetector _poseDetector =
      PoseDetector(options: PoseDetectorOptions(model: PoseDetectionModel.base));
  final AudioPlayer _fallbackPlayer = AudioPlayer();
  late final SpotifyService _spotify = SpotifyService(
    clientId: spotifyClientId,
    redirectUrl: spotifyRedirectUrl,
  );

  CameraController? _camera;
  CameraDescription? _description;
  bool _processing = false;
  bool _done = false;
  String _status = 'Starting…';
  Pose? _lastPose;
  Size _imageSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await _startMusic();
    final ok = await _startCamera();
    if (!ok && mounted) {
      setState(() => _status = 'Camera unavailable — grant camera permission.');
    }
  }

  Future<void> _startMusic() async {
    final ok = await _spotify.play(widget.spotifyUri);
    if (!ok) {
      // Spotify not available — fall back to a loud local alarm tone.
      try {
        await _fallbackPlayer.setReleaseMode(ReleaseMode.loop);
        await _fallbackPlayer.play(AssetSource('alarm.mp3'));
      } catch (_) {
        // No fallback asset bundled; the UI alone will prompt the user.
      }
    }
    if (mounted) setState(() => _status = 'Do your squats!');
  }

  Future<bool> _startCamera() async {
    if (!await Permission.camera.request().isGranted) return false;

    final cameras = await availableCameras();
    if (cameras.isEmpty) return false;
    _description = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      _description!,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup:
          Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
    );
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return false;
    }
    _camera = controller;
    await controller.startImageStream(_onFrame);
    setState(() {});
    return true;
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_processing || _done) return;
    _processing = true;
    try {
      final input =
          inputImageFromCameraImage(image, _camera!, _description!);
      if (input == null) return;

      final poses = await _poseDetector.processImage(input);
      final pose = poses.isNotEmpty ? poses.first : null;

      bool repCompleted = false;
      if (pose != null) repCompleted = _squats.addPose(pose);

      if (mounted) {
        setState(() {
          _lastPose = pose;
          _imageSize = Size(image.width.toDouble(), image.height.toDouble());
        });
      }

      if (repCompleted && _squats.count >= widget.targetReps) {
        await _finish();
      }
    } catch (_) {
      // Drop the frame on any transient processing error.
    } finally {
      _processing = false;
    }
  }

  Future<void> _finish() async {
    if (_done) return;
    _done = true;
    await _spotify.pause();
    await _fallbackPlayer.stop();
    await _camera?.stopImageStream();
    if (mounted) setState(() => _status = 'Done! 🎉');
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _camera?.dispose();
    _poseDetector.close();
    _fallbackPlayer.dispose();
    _spotify.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _squats.count / widget.targetReps;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_camera != null && _camera!.value.isInitialized)
              _CameraWithOverlay(
                controller: _camera!,
                pose: _lastPose,
                imageSize: _imageSize,
                lensDirection: _description!.lensDirection,
              )
            else
              const Center(
                child: CircularProgressIndicator(color: Color(0xFF1DB954)),
              ),
            Positioned(
              top: 24,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Text(
                    _status,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 40,
              left: 24,
              right: 24,
              child: Column(
                children: [
                  Text(
                    '${_squats.count} / ${widget.targetReps}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 14,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF1DB954)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'stage: ${_squats.stage}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraWithOverlay extends StatelessWidget {
  const _CameraWithOverlay({
    required this.controller,
    required this.pose,
    required this.imageSize,
    required this.lensDirection,
  });

  final CameraController controller;
  final Pose? pose;
  final Size imageSize;
  final CameraLensDirection lensDirection;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(controller),
        if (pose != null && imageSize != Size.zero)
          CustomPaint(
            painter: PosePainter(
              pose: pose,
              imageSize: imageSize,
              rotation: InputImageRotation.rotation0deg,
              cameraLensDirection: lensDirection,
            ),
          ),
      ],
    );
  }
}
