"""Streaming time stretch (WSOLA) for SAPI's speaking rate.

The model has no speed control, and playing the audio faster would raise her pitch. WSOLA
cuts the audio into overlapping windows and lays them down closer together (faster) or
further apart (slower), shifting each window a little so its waveform lines up with what is
already there. Pitch and timbre stay; only the timing changes.
"""

from __future__ import annotations

import numpy as np


def rate_to_speed(rate: int) -> float:
    """SAPI rate (-10..10) to a speed factor: 10 is three times as fast, -10 a third."""
    rate = max(-10, min(10, int(rate)))
    return float(min(2.5, max(0.4, 3.0 ** (rate / 10.0))))


class Wsola:
    def __init__(self, speed: float, sample_rate: int = 24000, frame_ms: float = 40.0, search_ms: float = 12.0):
        self.speed = float(speed)
        self.frame = int(sample_rate * frame_ms / 1000) // 2 * 2
        self.hop_out = self.frame // 2
        self.hop_in = self.hop_out * self.speed
        self.search = int(sample_rate * search_ms / 1000)
        n = np.arange(self.frame)
        self.window = (0.5 - 0.5 * np.cos(2 * np.pi * n / self.frame)).astype(np.float32)  # sums to 1 at 50% overlap
        self.buffer = np.zeros(0, dtype=np.float32)
        self.offset = 0                 # input index of buffer[0]
        self.position = 0.0             # input index of the next analysis frame (nominal)
        self.previous: int | None = None  # input index of the last frame laid down
        self.tail = np.zeros(self.frame - self.hop_out, dtype=np.float32)
        self.passthrough = abs(self.speed - 1.0) < 1e-3
        self.taken = 0                  # input samples pushed
        self.given = 0                  # output samples returned

    def _frame_at(self, index: int) -> np.ndarray:
        start = index - self.offset
        return self.buffer[start:start + self.frame]

    def _best(self, nominal: int) -> int:
        """The start near `nominal` whose frame best continues the previous frame."""
        if self.previous is None:
            return nominal
        target = self._frame_at(self.previous + self.hop_out)[: self.frame - self.hop_out]
        lo = max(self.offset, nominal - self.search)
        hi = nominal + self.search
        candidates = self.buffer[lo - self.offset: hi - self.offset + len(target)]
        if len(candidates) < len(target) or not np.any(target):
            return nominal
        corr = np.correlate(candidates, target, mode="valid")
        energy = np.sqrt(np.convolve(candidates ** 2, np.ones(len(target), dtype=np.float32), mode="valid")) + 1e-6
        return lo + int(np.argmax(corr / energy))

    def _need(self) -> int:
        """Input index (exclusive) that must be buffered before the next frame can be placed."""
        nominal = int(round(self.position))
        need = nominal + self.search + self.frame
        if self.previous is not None:
            need = max(need, self.previous + self.hop_out + self.frame)
        return need

    def _step(self) -> np.ndarray:
        nominal = int(round(self.position))
        start = self._best(nominal)
        frame = self._frame_at(start) * self.window
        out = frame[: self.hop_out].copy()
        out[: len(self.tail)] += self.tail[: self.hop_out]
        tail = frame[self.hop_out:].copy()
        overlap = len(self.tail) - self.hop_out
        if overlap > 0:
            tail[:overlap] += self.tail[self.hop_out:]
        self.tail = tail
        self.previous = start
        self.position += self.hop_in
        # Drop input no later frame can reach.
        keep_from = min(int(self.position) - self.search, start + self.hop_out) - 1
        if keep_from > self.offset:
            self.buffer = self.buffer[keep_from - self.offset:]
            self.offset = keep_from
        return out

    def push(self, samples: np.ndarray) -> np.ndarray:
        samples = np.asarray(samples, dtype=np.float32)
        if self.passthrough:
            return samples
        self.taken += len(samples)
        self.buffer = np.concatenate([self.buffer, samples])
        outs = []
        while self.offset + len(self.buffer) >= self._need():
            outs.append(self._step())
        out = np.concatenate(outs) if outs else np.zeros(0, dtype=np.float32)
        self.given += len(out)
        return out

    def flush(self) -> np.ndarray:
        """The rest, once the input has ended: as many samples as make the whole output
        `input / speed` long."""
        if self.passthrough:
            return np.zeros(0, dtype=np.float32)
        target = int(round(self.taken / self.speed))
        remaining = max(0, target - self.given)
        taken = self.taken
        out = np.concatenate([self.push(np.zeros(self.frame + 2 * self.search, dtype=np.float32)), self.tail])
        self.taken = taken
        self.tail = np.zeros(0, dtype=np.float32)
        out = out[:remaining]
        if len(out) < remaining:
            out = np.concatenate([out, np.zeros(remaining - len(out), dtype=np.float32)])
        self.given = target
        return out
