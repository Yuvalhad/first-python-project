import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Turns a stream of ML Kit [Pose] results into a squat rep count.
///
/// The detector watches the knee angle (hip–knee–ankle). When the knees bend
/// past [downAngle] the user is "down"; when they straighten past [upAngle]
/// again we count one completed squat. Counting on the up-transition means
/// each rep is counted exactly once.
class SquatDetector {
  SquatDetector({
    this.downAngle = 100.0,
    this.upAngle = 160.0,
    this.minLikelihood = 0.5,
  });

  /// Knee angle (degrees) below which the user is considered squatting.
  final double downAngle;

  /// Knee angle (degrees) above which the user is considered standing.
  final double upAngle;

  /// Minimum landmark likelihood before a measurement is trusted.
  final double minLikelihood;

  int _count = 0;
  bool _isDown = false;

  int get count => _count;

  /// Current stage, for UI feedback ("up" / "down").
  String get stage => _isDown ? 'down' : 'up';

  void reset() {
    _count = 0;
    _isDown = false;
  }

  /// Feed one detected pose. Returns `true` if a new rep was just completed.
  bool addPose(Pose pose) {
    final left = _kneeAngle(
      pose,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.leftKnee,
      PoseLandmarkType.leftAnkle,
    );
    final right = _kneeAngle(
      pose,
      PoseLandmarkType.rightHip,
      PoseLandmarkType.rightKnee,
      PoseLandmarkType.rightAnkle,
    );

    final angles = [left, right].whereType<double>().toList();
    if (angles.isEmpty) return false; // Legs not clearly visible.

    // Use the more-bent leg so one well-tracked leg is enough.
    final kneeAngle = angles.reduce(math.min);

    if (kneeAngle < downAngle) {
      _isDown = true;
    } else if (kneeAngle > upAngle && _isDown) {
      _isDown = false;
      _count++;
      return true;
    }
    return false;
  }

  double? _kneeAngle(
    Pose pose,
    PoseLandmarkType hipType,
    PoseLandmarkType kneeType,
    PoseLandmarkType ankleType,
  ) {
    final hip = pose.landmarks[hipType];
    final knee = pose.landmarks[kneeType];
    final ankle = pose.landmarks[ankleType];
    if (hip == null || knee == null || ankle == null) return null;
    if (hip.likelihood < minLikelihood ||
        knee.likelihood < minLikelihood ||
        ankle.likelihood < minLikelihood) {
      return null;
    }
    return _angleBetween(hip, knee, ankle);
  }

  /// Angle in degrees at vertex [b] formed by points a-b-c.
  double _angleBetween(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final radians = math.atan2(c.y - b.y, c.x - b.x) -
        math.atan2(a.y - b.y, a.x - b.x);
    var degrees = (radians * 180.0 / math.pi).abs();
    if (degrees > 180.0) degrees = 360.0 - degrees;
    return degrees;
  }
}
