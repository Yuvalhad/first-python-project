"""Spotify playback control for the alarm.

Wraps Spotipy so the alarm can start music when it fires and pause it once the
squats are done. Requires a Spotify Premium account (the Web API only allows
playback control for Premium users).

Set these environment variables (e.g. in a .env file):
    SPOTIPY_CLIENT_ID
    SPOTIPY_CLIENT_SECRET
    SPOTIPY_REDIRECT_URI   (e.g. http://localhost:8888/callback)
    ALARM_PLAYLIST_URI     (optional, e.g. spotify:playlist:...)
"""

from __future__ import annotations

import os
from typing import Optional

import spotipy
from spotipy.oauth2 import SpotifyOAuth


# Scopes needed to read devices and start/stop playback.
SCOPE = "user-modify-playback-state user-read-playback-state"


class SpotifyPlayer:
    def __init__(self, playlist_uri: Optional[str] = None):
        self.playlist_uri = playlist_uri or os.getenv("ALARM_PLAYLIST_URI")
        self._client = spotipy.Spotify(auth_manager=SpotifyOAuth(scope=SCOPE))
        self._device_id: Optional[str] = None

    def _pick_device(self) -> str:
        """Return an active device id, preferring one that's already active."""
        devices = self._client.devices().get("devices", [])
        if not devices:
            raise RuntimeError(
                "No Spotify devices found. Open Spotify on your phone or "
                "computer so the alarm has somewhere to play."
            )
        active = next((d for d in devices if d.get("is_active")), None)
        device = active or devices[0]
        return device["id"]

    def start(self) -> None:
        """Begin playback of the alarm playlist (or resume current context)."""
        self._device_id = self._pick_device()
        kwargs = {"device_id": self._device_id}
        if self.playlist_uri:
            kwargs["context_uri"] = self.playlist_uri
        self._client.start_playback(**kwargs)
        # Crank it up so it actually wakes you.
        try:
            self._client.volume(90, device_id=self._device_id)
        except spotipy.SpotifyException:
            pass  # Some devices don't support volume control via the API.

    def stop(self) -> None:
        """Pause playback. Safe to call even if nothing is playing."""
        try:
            self._client.pause_playback(device_id=self._device_id)
        except spotipy.SpotifyException:
            pass


if __name__ == "__main__":
    import time

    player = SpotifyPlayer()
    print("Starting playback for 5 seconds...")
    player.start()
    time.sleep(5)
    player.stop()
    print("Stopped.")
