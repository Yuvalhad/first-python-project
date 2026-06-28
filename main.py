"""Spotify Squat Alarm — command-line entry point.

Examples:
    # Ring right now, 15 squats to silence it:
    python main.py

    # Ring at 07:30, require 20 squats:
    python main.py --time 07:30 --reps 20

    # Headless (no preview window), useful on a server/Raspberry Pi:
    python main.py --no-window
"""

from __future__ import annotations

import argparse
import datetime as dt

from alarm_clock import AlarmConfig, SquatAlarm

try:
    from dotenv import load_dotenv

    load_dotenv()
except ImportError:
    pass  # python-dotenv is optional; env vars can be set by other means.


def _parse_time(value: str) -> dt.time:
    try:
        return dt.datetime.strptime(value, "%H:%M").time()
    except ValueError:
        raise argparse.ArgumentTypeError(
            f"Invalid time {value!r}; expected HH:MM (24-hour), e.g. 07:30."
        )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="An alarm clock that only stops once you've done your squats."
    )
    parser.add_argument(
        "--time",
        type=_parse_time,
        default=None,
        help="Alarm time as HH:MM (24-hour). Omit to ring immediately.",
    )
    parser.add_argument(
        "--reps",
        type=int,
        default=15,
        help="Number of squats required to stop the alarm (default: 15).",
    )
    parser.add_argument(
        "--camera",
        type=int,
        default=0,
        help="Webcam index to use (default: 0).",
    )
    parser.add_argument(
        "--no-window",
        action="store_true",
        help="Run without the camera preview window.",
    )
    args = parser.parse_args()

    config = AlarmConfig(
        alarm_time=args.time,
        target_reps=args.reps,
        camera_index=args.camera,
        show_window=not args.no_window,
    )

    try:
        SquatAlarm(config).run()
    except KeyboardInterrupt:
        print("\nAlarm cancelled.")


if __name__ == "__main__":
    main()
