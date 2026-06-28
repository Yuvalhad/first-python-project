import 'package:flutter_test/flutter_test.dart';

import 'package:squat_alarm/services/squat_detector.dart';

void main() {
  test('SquatDetector starts at zero and in the up stage', () {
    final detector = SquatDetector();
    expect(detector.count, 0);
    expect(detector.stage, 'up');
  });

  test('reset returns the detector to its initial state', () {
    final detector = SquatDetector();
    detector.reset();
    expect(detector.count, 0);
    expect(detector.stage, 'up');
  });
}
