"""Squat counting using computer vision (MediaPipe Pose).

The counter watches the angle of the knees. A squat is counted on the
transition from the "down" position back up to the "up" (standing) position,
so each full rep is counted exactly once.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Callable, Optional

import cv2
import mediapipe as mp


# MediaPipe pose landmark indices we care about (left and right legs).
mp_pose = mp.solutions.pose
mp_drawing = mp.solutions.drawing_utils

LEFT_HIP = mp_pose.PoseLandmark.LEFT_HIP.value
LEFT_KNEE = mp_pose.PoseLandmark.LEFT_KNEE.value
LEFT_ANKLE = mp_pose.PoseLandmark.LEFT_ANKLE.value
RIGHT_HIP = mp_pose.PoseLandmark.RIGHT_HIP.value
RIGHT_KNEE = mp_pose.PoseLandmark.RIGHT_KNEE.value
RIGHT_ANKLE = mp_pose.PoseLandmark.RIGHT_ANKLE.value


def _angle(a, b, c) -> float:
    """Return the angle (in degrees) at point ``b`` formed by a-b-c."""
    radians = math.atan2(c[1] - b[1], c[0] - b[0]) - math.atan2(a[1] - b[1], a[0] - b[0])
    angle = abs(math.degrees(radians))
    if angle > 180.0:
        angle = 360.0 - angle
    return angle


@dataclass
class SquatConfig:
    target_reps: int = 15
    # Knee angle below this (deeply bent) counts as the bottom of a squat.
    down_angle: float = 100.0
    # Knee angle above this (legs straight) counts as standing.
    up_angle: float = 160.0
    # Minimum landmark visibility before we trust the measurement.
    min_visibility: float = 0.5
    camera_index: int = 0
    show_window: bool = True


class SquatCounter:
    """Counts squats from a webcam feed until a target is reached."""

    def __init__(self, config: Optional[SquatConfig] = None):
        self.config = config or SquatConfig()
        self.count = 0
        # State machine: "up" (standing) <-> "down" (squatting).
        self._stage = "up"

    def _knee_angle(self, landmarks, hip_i, knee_i, ankle_i) -> Optional[float]:
        hip, knee, ankle = landmarks[hip_i], landmarks[knee_i], landmarks[ankle_i]
        if min(hip.visibility, knee.visibility, ankle.visibility) < self.config.min_visibility:
            return None
        return _angle(
            (hip.x, hip.y),
            (knee.x, knee.y),
            (ankle.x, ankle.y),
        )

    def _update(self, landmarks) -> None:
        """Advance the squat state machine given the current pose."""
        left = self._knee_angle(landmarks, LEFT_HIP, LEFT_KNEE, LEFT_ANKLE)
        right = self._knee_angle(landmarks, RIGHT_HIP, RIGHT_KNEE, RIGHT_ANKLE)

        angles = [a for a in (left, right) if a is not None]
        if not angles:
            return  # Legs not clearly visible this frame.

        # Use the more-bent leg so a single clearly tracked leg is enough.
        knee_angle = min(angles)

        if knee_angle < self.config.down_angle:
            self._stage = "down"
        elif knee_angle > self.config.up_angle and self._stage == "down":
            self._stage = "up"
            self.count += 1

    def run(self, on_rep: Optional[Callable[[int], None]] = None) -> int:
        """Open the camera and count squats until the target is hit.

        ``on_rep`` is called with the new count after each completed rep.
        Returns the final count. Pressing 'q' aborts early.
        """
        cap = cv2.VideoCapture(self.config.camera_index)
        if not cap.isOpened():
            raise RuntimeError(
                f"Could not open camera index {self.config.camera_index}. "
                "Check that a webcam is connected and not in use."
            )

        target = self.config.target_reps
        try:
            with mp_pose.Pose(min_detection_confidence=0.5,
                              min_tracking_confidence=0.5) as pose:
                while self.count < target:
                    ok, frame = cap.read()
                    if not ok:
                        continue

                    # MediaPipe expects RGB; OpenCV gives BGR.
                    image = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
                    image.flags.writeable = False
                    results = pose.process(image)

                    previous = self.count
                    if results.pose_landmarks:
                        self._update(results.pose_landmarks.landmark)
                    if self.count != previous and on_rep is not None:
                        on_rep(self.count)

                    if self.config.show_window:
                        if not self._render(frame, results, target):
                            break  # User pressed 'q'.
        finally:
            cap.release()
            if self.config.show_window:
                cv2.destroyAllWindows()

        return self.count

    def _render(self, frame, results, target: int) -> bool:
        """Draw the skeleton and counter overlay. Returns False to quit."""
        if results.pose_landmarks:
            mp_drawing.draw_landmarks(
                frame, results.pose_landmarks, mp_pose.POSE_CONNECTIONS
            )

        cv2.rectangle(frame, (0, 0), (300, 90), (245, 117, 16), -1)
        cv2.putText(frame, "SQUATS", (15, 25),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1, cv2.LINE_AA)
        cv2.putText(frame, f"{self.count} / {target}", (15, 75),
                    cv2.FONT_HERSHEY_SIMPLEX, 1.4, (255, 255, 255), 2, cv2.LINE_AA)
        cv2.putText(frame, f"stage: {self._stage}", (160, 25),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1, cv2.LINE_AA)

        cv2.imshow("Squat Alarm - do your squats! (press q to quit)", frame)
        return cv2.waitKey(5) & 0xFF != ord("q")


if __name__ == "__main__":
    # Standalone test: just count squats, no alarm/Spotify involved.
    counter = SquatCounter()
    print("Counting squats. Stand in front of the camera...")
    final = counter.run(on_rep=lambda c: print(f"Squat #{c}!"))
    print(f"Done. Total squats: {final}")
