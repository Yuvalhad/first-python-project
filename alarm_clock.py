"""Spotify Squat Alarm.

An alarm clock that won't shut up. When it goes off it starts blasting Spotify,
and the only way to silence it is to do a set number of squats in front of your
webcam. Computer vision counts the reps; once you hit the target the music
stops.
"""

from __future__ import annotations

import datetime as dt
import time
from dataclasses import dataclass
from typing import Optional

from squat_counter import SquatConfig, SquatCounter


@dataclass
class AlarmConfig:
    alarm_time: Optional[dt.time] = None  # None -> ring immediately.
    target_reps: int = 15
    camera_index: int = 0
    show_window: bool = True


def _seconds_until(target: dt.time) -> float:
    """Seconds from now until the next occurrence of ``target`` (today/tomorrow)."""
    now = dt.datetime.now()
    target_dt = now.replace(
        hour=target.hour, minute=target.minute, second=target.second, microsecond=0
    )
    if target_dt <= now:
        target_dt += dt.timedelta(days=1)
    return (target_dt - now).total_seconds()


class SquatAlarm:
    def __init__(self, config: Optional[AlarmConfig] = None, player=None):
        self.config = config or AlarmConfig()
        # Inject the player so the alarm can run without Spotify (e.g. tests).
        self._player = player

    def _wait_for_alarm(self) -> None:
        if self.config.alarm_time is None:
            return
        seconds = _seconds_until(self.config.alarm_time)
        wake_at = (dt.datetime.now() + dt.timedelta(seconds=seconds)).strftime("%H:%M:%S")
        print(f"⏰ Alarm set for {wake_at} ({int(seconds)}s from now). Sleeping...")
        # Sleep in short chunks so a Ctrl-C is responsive.
        while seconds > 0:
            time.sleep(min(seconds, 1.0))
            seconds -= 1.0

    def _get_player(self):
        if self._player is not None:
            return self._player
        # Imported lazily so the CV-only path doesn't need Spotify configured.
        from spotify_player import SpotifyPlayer

        self._player = SpotifyPlayer()
        return self._player

    def run(self) -> None:
        self._wait_for_alarm()

        print("🎵 WAKE UP! Starting the music...")
        player = self._get_player()
        player.start()

        target = self.config.target_reps
        print(f"😈 The music won't stop until you do {target} squats. Get up!")

        counter = SquatCounter(
            SquatConfig(
                target_reps=target,
                camera_index=self.config.camera_index,
                show_window=self.config.show_window,
            )
        )

        def announce(count: int) -> None:
            remaining = target - count
            if remaining > 0:
                print(f"💪 Squat {count}/{target} — {remaining} to go!")
            else:
                print(f"✅ Squat {count}/{target} — done!")

        try:
            final = counter.run(on_rep=announce)
        finally:
            # Always silence the music, even if the user aborted with 'q'/Ctrl-C.
            player.stop()

        if final >= target:
            print("🎉 Nice work — alarm off. Have a great day!")
        else:
            print(f"⚠️ Stopped early at {final}/{target} squats. Music paused.")
