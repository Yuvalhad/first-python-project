# Spotify Squat Alarm ⏰💪

An alarm clock that **refuses to turn off when you wake up**. When it goes off it
starts blasting music from Spotify — and the only way to silence it is to do
**15 squats**. Computer vision counts the reps in real time, and the moment you
finish, the music stops.

## 📱 The mobile app (iPhone + Android) — `mobile/`

The real, cross-platform app lives in **[`mobile/`](mobile/)**. It's a **Flutter**
app that runs on **both iPhone and Android**, using on-device computer vision
(Google ML Kit pose detection) to count squats and the Spotify SDK to control
playback. See **[`mobile/README.md`](mobile/README.md)** for setup and build
instructions.

## 🐍 Desktop prototype (Python)

The Python files in the repo root are the original **desktop prototype** (webcam
+ MediaPipe + Spotipy). It's a quick way to see the idea working on a computer;
the mobile app above is the production version.

## How the desktop prototype works

| Component | File | What it does |
|-----------|------|--------------|
| Squat counting (computer vision) | `squat_counter.py` | Uses MediaPipe Pose to track your hips/knees/ankles, measures the knee angle, and counts a rep each time you go down and stand back up. |
| Spotify control | `spotify_player.py` | Uses Spotipy to start the alarm music and pause it once you're done. |
| Alarm logic | `alarm_clock.py` | Waits until the alarm time, starts the music, runs the squat counter, then stops the music. |
| CLI entry point | `main.py` | Parses options (time, number of reps, camera). |

## Setup

1. **Install dependencies** (a webcam is required):
   ```bash
   pip install -r requirements.txt
   ```

2. **Create a Spotify app** at <https://developer.spotify.com/dashboard>
   to get a Client ID and Secret. Add `http://localhost:8888/callback` as a
   Redirect URI in the app settings.

   > ℹ️ Controlling playback requires **Spotify Premium**.

3. **Configure credentials**: copy `.env.example` to `.env` and fill in your
   values.
   ```bash
   cp .env.example .env
   ```

4. **Open Spotify** on any device (phone/desktop) so there's somewhere to play.

## Usage

```bash
# Ring right now; 15 squats to silence it:
python main.py

# Ring at 07:30, require 20 squats:
python main.py --time 07:30 --reps 20

# No preview window (e.g. on a Raspberry Pi):
python main.py --no-window
```

Press **q** in the camera window to abort early (the music will still stop).

## Testing the pieces separately

```bash
python squat_counter.py    # Just count squats — no alarm, no Spotify.
python spotify_player.py    # Play 5 seconds of the alarm playlist, then stop.
```

## Tuning the squat detection

If reps aren't counting well, tweak the thresholds in `SquatConfig`
(`squat_counter.py`):

- `down_angle` (default `100°`) — how deep a squat must be to register as "down".
  Raise it if your squats are shallow.
- `up_angle` (default `160°`) — how straight your legs must be to count as
  "standing".
- `min_visibility` — lower this if the camera can't see your legs well.

Make sure your **full body (especially your legs)** is visible in the frame and
that you're well lit.
