"""When to start sending audio so playback never runs dry.

The model makes 12.5 codec frames per second of speech. If it makes them faster than they
play, the first few frames can go out at once. If it is slower (a busy GPU, the 8 GB card
while the game renders), playback would catch up with generation and stutter. Starting
playback with f0 frames buffered, for a line of N frames generated at `speed` times real
time, playback never catches up while

    f0 >= N * (1 - speed / playback)

where `playback` is how many times real time the audio plays (above 1 for a faster SAPI
rate). Audio already queued from an earlier sentence (`banked`, B frames) plays while this one
generates. With s = speed / playback, if B * s >= N * (1 - s) the queue lasts until this
sentence has caught up and its frames can go out at once; if not, the queue runs dry first
whatever is done, and the hold above applies (a pause between sentences, not mid-word).
N is estimated from the text, the speed from the lines before (and, once a few frames
of this line are made, from this line itself).
"""

from __future__ import annotations

import math
from dataclasses import dataclass

class Cancelled(Exception):
    """Raised inside generation to stop it (the client hung up). Here, not in streaming.py, so
    the server's HTTP side imports no torch (the --stub server runs without it)."""


FRAME_RATE = 12.5           # codec frames per second of speech
SAMPLES_PER_FRAME = 1920    # at 24 kHz
SAMPLE_RATE = 24000


def estimate_frames(text: str, chars_per_second: float = 13.0) -> int:
    """A generous estimate of a line's length in frames (generous: running short of the
    estimate risks a gap at the end, running over only delays the start a little)."""
    seconds = max(1.0, len(text) / chars_per_second) + 0.4
    return math.ceil(seconds * FRAME_RATE)


def frame_cap(text: str) -> int:
    """max_new_tokens for a line: three times its expected length (as the sampler does), so a
    line that never stops is cut off instead of running on."""
    return max(120, int(len(text) / 14 * FRAME_RATE * 3))


@dataclass
class Pacer:
    est_frames: int
    prior_speed: float = 1.0          # generated seconds per wall second, from earlier lines
    playback: float = 1.0             # >1 when the audio is sped up (SAPI rate)
    first_frames: int = 3             # never start with less than this (one decode's worth)
    margin: float = 1.2               # safety factor on the speed
    min_live_frames: int = 4          # frames of this line before its own speed is trusted
    banked_frames: int = 0            # audio already sent and not yet played (earlier sentences)
    max_wait_s: float | None = None   # release by then whatever the maths says (the bridge gives
                                      # up on a line with no audio after 6 s)

    def hold(self, speed: float) -> int:
        effective = speed / (self.margin * self.playback)
        if effective >= 1.0:
            return self.first_frames
        needed = self.est_frames * (1.0 - effective)
        if self.banked_frames * effective >= needed:
            return self.first_frames  # what is queued lasts until this sentence catches up
        return max(self.first_frames, math.ceil(needed))

    def speed(self, frames: int, elapsed: float) -> float:
        if frames >= self.min_live_frames and elapsed > 0:
            # `elapsed` runs from the first frame, so it spans frames - 1 frame times.
            live = (frames - 1) / FRAME_RATE / elapsed
            # Lean on this line's own speed as it gets more frames.
            weight = min(1.0, frames / 25.0)
            return weight * live + (1.0 - weight) * self.prior_speed
        return self.prior_speed

    def ready(self, frames: int, elapsed: float, waited: float = 0.0) -> bool:
        """frames made so far; elapsed: wall seconds since the first frame; waited: since the
        request came in."""
        if self.max_wait_s is not None and waited >= self.max_wait_s and frames >= self.first_frames:
            return True
        return frames >= min(self.hold(self.speed(frames, elapsed)), self.est_frames)


class SpeedMeter:
    """Exponential average of generation speed across lines."""

    def __init__(self, initial: float = 1.0, weight: float = 0.3):
        self.value = initial
        self.weight = weight
        self.samples = 0

    def add(self, frames: int, seconds: float) -> None:
        if frames < 4 or seconds <= 0:
            return
        speed = frames / FRAME_RATE / seconds
        self.value = speed if self.samples == 0 else (1 - self.weight) * self.value + self.weight * speed
        self.samples += 1
