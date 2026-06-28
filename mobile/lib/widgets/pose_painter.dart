import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Draws the detected skeleton over the camera preview so the user can see the
/// computer vision tracking their body in real time.
class PosePainter extends CustomPainter {
  PosePainter({
    required this.pose,
    required this.imageSize,
    required this.rotation,
    required this.cameraLensDirection,
  });

  final Pose? pose;
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection cameraLensDirection;

  static const _connections = <List<PoseLandmarkType>>[
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final current = pose;
    if (current == null) return;

    final jointPaint = Paint()
      ..color = const Color(0xFF1DB954) // Spotify green.
      ..strokeWidth = 6
      ..style = PaintingStyle.fill;
    final bonePaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..strokeWidth = 4;

    Offset? at(PoseLandmarkType type) {
      final lm = current.landmarks[type];
      if (lm == null) return null;
      return Offset(
        _scaleX(lm.x, size),
        _scaleY(lm.y, size),
      );
    }

    for (final bone in _connections) {
      final a = at(bone[0]);
      final b = at(bone[1]);
      if (a != null && b != null) canvas.drawLine(a, b, bonePaint);
    }
    for (final lm in current.landmarks.values) {
      canvas.drawCircle(
        Offset(_scaleX(lm.x, size), _scaleY(lm.y, size)),
        4,
        jointPaint,
      );
    }
  }

  double _scaleX(double x, Size size) {
    final scaled = x * size.width / imageSize.width;
    // Mirror the front camera so it reads like a mirror.
    return cameraLensDirection == CameraLensDirection.front
        ? size.width - scaled
        : scaled;
  }

  double _scaleY(double y, Size size) => y * size.height / imageSize.height;

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) =>
      oldDelegate.pose != pose;
}
