import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:squat_alarm/services/squat_detector.dart';

/// Builds a real ML Kit [Pose] whose knees are bent to [kneeAngle] degrees,
/// by placing hip/knee/ankle landmarks that geometrically produce that angle.
/// This drives the *actual* production geometry + counting code.
Pose poseWithKneeAngle(double kneeAngle) {
  // The detector measures the angle at the knee between knee→hip and
  // knee→ankle. With the hip straight above the knee, an ankle placed at
  // theta = (180 - kneeAngle) yields exactly that knee angle.
  final theta = (180 - kneeAngle) * math.pi / 180.0;
  const len = 100.0;

  PoseLandmark lm(PoseLandmarkType t, double x, double y) =>
      PoseLandmark(type: t, x: x, y: y, z: 0, likelihood: 1.0);

  Map<PoseLandmarkType, PoseLandmark> leg(
    double hipX,
    PoseLandmarkType hip,
    PoseLandmarkType knee,
    PoseLandmarkType ankle,
  ) {
    final kneeX = hipX;
    const kneeY = len;
    final ankleX = kneeX + len * math.sin(theta);
    final ankleY = kneeY + len * math.cos(theta);
    return {
      hip: lm(hip, hipX, 0),
      knee: lm(knee, kneeX, kneeY),
      ankle: lm(ankle, ankleX, ankleY),
    };
  }

  return Pose(landmarks: {
    ...leg(0, PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee,
        PoseLandmarkType.leftAnkle),
    ...leg(200, PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee,
        PoseLandmarkType.rightAnkle),
  });
}

/// One squat: stand (175°) -> go down (80°) -> stand back up (175°),
/// in small steps, like real camera frames.
Iterable<double> oneRepFrames() sync* {
  for (var a = 175.0; a >= 80.0; a -= 19) {
    yield a;
  }
  for (var a = 80.0; a <= 175.0; a += 19) {
    yield a;
  }
}

void main() {
  test('DEMO: counts 15 squats and stops the music', () {
    const target = 15;
    final detector = SquatDetector();

    // ignore: avoid_print
    print('🎵 Alarm ringing — music ON. Do $target squats to stop it!\n');

    var rep = 0;
    while (detector.count < target) {
      rep++;
      for (final angle in oneRepFrames()) {
        final completed = detector.addPose(poseWithKneeAngle(angle));
        if (completed) {
          final bar = '█' * detector.count + '░' * (target - detector.count);
          // ignore: avoid_print
          print('💪 Squat ${detector.count.toString().padLeft(2)}/$target  '
              '[$bar]  (knee straightened to ${angle.toStringAsFixed(0)}°)');
        }
      }
      // Safety valve so a logic bug can't loop forever in the demo.
      expect(rep, lessThanOrEqualTo(target + 2));
    }

    // ignore: avoid_print
    print('\n✅ Target reached at ${detector.count} squats — '
        'Spotify PAUSED. Alarm off. Good morning! ☀️');

    expect(detector.count, target);
  });

  test('DEMO: a half-squat (never straightens) does NOT count', () {
    final detector = SquatDetector();
    // Go down but only come back up to 140° (below the 160° "standing" gate).
    for (final a in [175.0, 120.0, 80.0, 120.0, 140.0]) {
      detector.addPose(poseWithKneeAngle(a));
    }
    // ignore: avoid_print
    print('Half-rep (only reached 140°) -> count = ${detector.count} '
        '(correctly not counted)');
    expect(detector.count, 0);
  });
}
