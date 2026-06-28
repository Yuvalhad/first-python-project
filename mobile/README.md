# Squat Alarm 💪⏰ (iOS + Android)

A real cross-platform mobile app: an alarm clock that **plays Spotify when it
goes off and won't stop until you've done your squats**. The squats are counted
live, on-device, using computer vision (Google ML Kit pose detection) — no cloud,
no cost. The moment you hit the target (15 by default), the music stops.

Built with **Flutter**, so one codebase runs on both **iPhone and Android**.

## How it works

| Piece | File | What it does |
|-------|------|--------------|
| Squat counting (computer vision) | `lib/services/squat_detector.dart` | Reads the knee angle (hip–knee–ankle) from the detected pose and counts a rep on each down→up transition. |
| Camera → ML Kit bridge | `lib/services/input_image_converter.dart` | Converts the camera stream into ML Kit input, handling per-platform rotation/format. |
| Pose detection + live overlay | `lib/screens/alarm_screen.dart`, `lib/widgets/pose_painter.dart` | Runs ML Kit on each frame, draws the skeleton, and shows the live `X / 15` counter. |
| Spotify control | `lib/services/spotify_service.dart` | Starts and stops playback via the Spotify App Remote SDK. |
| Alarm scheduling | `lib/services/alarm_scheduler.dart` | Full-screen, exact, daily alarm via local notifications. |
| Settings + UI | `lib/screens/home_screen.dart`, `lib/models/alarm_settings.dart` | Pick the time and rep count; persisted across restarts. |

## Requirements

- **Flutter** 3.24+ (Dart 3.5+). Build with **JDK 17** for the bundled Gradle config.
- **Android**: API 23+ device. **iOS**: 15.5+ device (ML Kit) and a Mac with Xcode.
- A **Spotify** account (**Premium** is required to control playback) with the
  Spotify app installed on the phone.

## Setup

1. **Install dependencies**
   ```bash
   cd mobile
   flutter pub get
   ```

2. **Register a Spotify app** at <https://developer.spotify.com/dashboard>.
   - Copy the **Client ID**.
   - Add the redirect URI **`squatalarm://callback`** in the app's settings.
   - Register the iOS bundle id / Android package (`com.squatalarm.squat_alarm`,
     plus your signing SHA1 for Android) where Spotify asks for it.

3. **Plug in your Spotify Client ID** — either edit `lib/config.dart`, or pass it
   at build/run time:
   ```bash
   flutter run --dart-define=SPOTIFY_CLIENT_ID=xxxxxxxx \
               --dart-define=SPOTIFY_REDIRECT_URL=squatalarm://callback
   ```

4. *(Optional)* Drop an `alarm.mp3` into `assets/` for a loud fallback tone if
   Spotify isn't available. See `assets/README.md`.

5. **Run it**
   ```bash
   flutter run            # on a connected phone
   flutter build apk      # Android release
   flutter build ios      # iOS (on a Mac)
   ```

## Using the app

1. Set the alarm time and how many squats are required.
2. Toggle **Alarm enabled** and grant camera / notification / exact-alarm
   permissions.
3. When the alarm fires it launches full screen, starts the music, and opens the
   camera. Stand back so your **legs are visible**, then squat. Each rep is
   counted on screen; at the target the music stops automatically.

Use **Test now** on the home screen to try the squat flow immediately.

### Platform notes

- **Android** uses a full-screen intent + exact alarm, so the alarm pops over
  the lock screen even when the phone is idle.
- **iOS** restricts background app launches; the alarm arrives as a
  time-sensitive notification and tapping it opens the squat screen. Keep the
  app allowed to run and notifications enabled.

## Tuning the squat detection

In `lib/services/squat_detector.dart`:
- `downAngle` (default `100°`) — how deep a squat must be to register as "down".
- `upAngle` (default `160°`) — how straight your legs must be to count as "up".
- `minLikelihood` — lower it if the camera struggles to see your legs.

Good lighting and keeping your full body in frame make counting much more
reliable.

## Verified

`flutter pub get`, `flutter analyze` (no issues), and `flutter test` (squat
counter unit tests) all pass. Native device builds require the platform SDKs
above (Android SDK; Xcode for iOS).
