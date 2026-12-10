"""Pacing: where the cloned voice rushes, compared with Kafka's own recordings.

Measured on her archive recordings against the zero-shot clone saying the same lines: the clone
takes long lines about 25-30% faster, and most of the gap is in the
pauses. Her long lines spend 10-20% of their time in pauses, half a second to a second and a
half at sentence ends; the clone's spend about 6%, none over half a second. It also starts with
a third of a second of silence, which is only delay. Short lines are not rushed ("Does that
hurt?" came out slower than hers), so nothing here speeds up or slows down a whole line alone.

What is done, per sentence (the server generates sentences one at a time, so the break between
two is its own to set):
- leading silence cut to `lead_ms`, trailing silence to `tail_ms`;
- inside a piece of text, its pauses are lengthened, in order, to one target per mark: sentence
  ends and ellipses (short sentences are merged into one piece) to `sentence_pause_ms`, commas,
  colons, semicolons and dashes to `comma_pause_ms`. Only silences of at least `min_gap_ms` at
  40 dB below the loudest speech count: shorter or louder gaps are stops inside words;
- sentences of at least `tempo_min_chars` characters are slowed by `tempo` (WSOLA, so her pitch
  stays); and `sentence_pause_ms` of silence goes between sentences.

And the clone is dull above 8 kHz: 0.24% of its energy against 1.19% in her recordings (4-8 kHz:
2.24% against 2.67%). A high shelf from 9 kHz (`air_db`) brings some of that back: +6 dB gives
0.51% and 2.53%, +8 dB 0.67% and 2.66% (her 4-8 kHz exactly). The speech tokenizer itself only
carries about 0.8% there, so nothing gets all the way.
"""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Optional

import numpy as np

from .pacing import SAMPLE_RATE

# Marks inside a piece of text that the voice should pause at, in order. A piece can hold several
# short sentences (split_sentences merges those), so sentence ends count too.
_MARK = re.compile(r"\.{3,}|\u2026|[.!?]+|[,;:\u2013\u2014]|(?<=\s)-{1,2}(?=\s)")


@dataclass
class Prosody:
    sentence_pause_ms: float = 120.0
    comma_pause_ms: float = 0.0       # 0: leave pauses inside sentences as they are
    min_gap_ms: float = 100.0         # shorter silences are stops inside words, not pauses
    lead_ms: Optional[float] = None   # None: keep a sentence's leading silence as it is
    tail_ms: Optional[float] = None   # None: keep its trailing silence
    tempo: float = 1.0                # below 1 slows long sentences down
    tempo_min_chars: int = 40
    air_db: float = 0.0               # high shelf gain
    air_hz: float = 9000.0            # where the shelf starts

    @classmethod
    def for_clone(cls) -> "Prosody":
        """Defaults for the zero-shot clone (see the module's notes)."""
        return cls(sentence_pause_ms=450.0, comma_pause_ms=220.0, lead_ms=20.0, tail_ms=120.0, tempo=0.88,
                   air_db=6.0)

    def tempo_for(self, sentence: str) -> float:
        return self.tempo if len(sentence) >= self.tempo_min_chars else 1.0

    def pause_targets(self, text: str) -> list[float]:
        """The pauses inside `text`, in order, each as the least it should last (ms): sentence
        ends and ellipses get `sentence_pause_ms`, commas, colons, semicolons and dashes
        `comma_pause_ms`. Marks at the very end, and commas or colons between digits ("1,000",
        "3:30"), are not pauses. Nothing when comma_pause_ms is 0 (no shaping)."""
        if self.comma_pause_ms <= 0:
            return []
        targets = []
        for m in _MARK.finditer(text):
            mark, after = m.group(0), text[m.end():]
            if not after.strip():
                continue  # the end of the text
            before = text[m.start() - 1] if m.start() else ""
            if mark in (",", ":", ".") and before.isdigit() and after[:1].isdigit():
                continue  # a number: 1,000  3:30  2.5
            if mark[0] in ".!?\u2026":
                if not after[:1].isspace():
                    continue  # "e.g." "a.m." inside a word
                targets.append(self.sentence_pause_ms)
            else:
                targets.append(self.comma_pause_ms)
        return targets


class PauseShaper:
    """Streams one piece of text's audio through: trims its leading and trailing silence and
    lengthens its pauses, in order, to the targets given. Silence is held back until it is known
    whether speech follows, so only pauses are delayed, never speech."""

    def __init__(self, targets_ms: list[float], min_gap_ms: float = 100.0, lead_ms: Optional[float] = 20.0,
                 tail_ms: Optional[float] = 120.0, sample_rate: int = SAMPLE_RATE, hop_ms: float = 10.0,
                 floor_db: float = -40.0, quiet: float = 0.003):
        self.sr = sample_rate
        self.hop = int(sample_rate * hop_ms / 1000)
        self.targets = [int(sample_rate * t / 1000) for t in targets_ms]
        self.min_gap = int(sample_rate * min_gap_ms / 1000)
        self.lead = None if lead_ms is None else int(sample_rate * lead_ms / 1000)
        self.tail = None if tail_ms is None else int(sample_rate * tail_ms / 1000)
        self.ratio = 10 ** (floor_db / 20)
        self.quiet = quiet                 # absolute level counted as silence before any speech
        self.level = 0.0                   # loudest hop so far (RMS)
        self.started = False
        self.pending = np.zeros(0, dtype=np.float32)
        self.held: list[np.ndarray] = []   # silence after speech, not yet sent
        self.preroll = np.zeros(0, dtype=np.float32)

    def _silent(self, rms: float) -> bool:
        if self.level == 0.0:
            return rms < self.quiet        # before any speech: an absolute floor
        return rms < self.level * self.ratio

    def _release_gap(self) -> list[np.ndarray]:
        """The held silence, now that speech follows it: lengthened if it is a pause to shape."""
        if not self.held:
            return []
        gap = np.concatenate(self.held)
        self.held = []
        if self.targets and len(gap) >= self.min_gap:
            target = self.targets.pop(0)
            if len(gap) < target:
                half = len(gap) // 2
                gap = np.concatenate([gap[:half], np.zeros(target - len(gap), dtype=np.float32), gap[half:]])
        return [gap]

    def push(self, samples: np.ndarray) -> np.ndarray:
        samples = np.asarray(samples, dtype=np.float32)
        self.pending = np.concatenate([self.pending, samples])
        out: list[np.ndarray] = []
        whole = len(self.pending) // self.hop * self.hop
        for start in range(0, whole, self.hop):
            hop = self.pending[start:start + self.hop]
            rms = float(np.sqrt(np.mean(hop * hop)))
            silent = self._silent(rms)
            if not silent:
                self.level = max(self.level, rms)
            if not self.started:
                if silent:
                    if self.lead is None:
                        out.append(hop)  # leading silence kept as it is
                    else:
                        self.preroll = np.concatenate([self.preroll, hop])[-self.lead:] if self.lead else self.preroll[:0]
                else:
                    self.started = True
                    out += [self.preroll, hop]
                continue
            if silent:
                self.held.append(hop)
            else:
                out += self._release_gap()
                out.append(hop)
        self.pending = self.pending[whole:]
        return np.concatenate(out) if out else np.zeros(0, dtype=np.float32)

    def flush(self) -> np.ndarray:
        """The end of the sentence: what is left, with its trailing silence cut to `tail_ms`."""
        rest = self.pending
        self.pending = np.zeros(0, dtype=np.float32)
        if len(rest) and not self._silent(float(np.sqrt(np.mean(rest * rest)))):
            if not self.started:
                self.started = True
                return np.concatenate([self.preroll, rest])
            return np.concatenate(self._release_gap() + [rest])  # speech to the very end
        if not self.started:
            # Nothing but silence: dropped, unless silence is kept as it is.
            return rest if self.lead is None else np.zeros(0, dtype=np.float32)
        tail = np.concatenate(self.held + [rest]) if (self.held or len(rest)) else np.zeros(0, dtype=np.float32)
        self.held = []
        return tail if self.tail is None else tail[:self.tail]


class HighShelf:
    """A streaming high-shelf filter (RBJ biquad): `gain_db` above `freq`, nothing below."""

    def __init__(self, gain_db: float, freq: float = 9000.0, sample_rate: int = SAMPLE_RATE, slope: float = 0.8):
        self.active = abs(gain_db) > 1e-3
        if not self.active:
            return
        from scipy.signal import lfilter_zi  # scipy comes with librosa (qwen_tts); the stub never gets here

        a_ = 10 ** (gain_db / 40)
        w = 2 * np.pi * freq / sample_rate
        cos, sin = np.cos(w), np.sin(w)
        alpha = sin / 2 * np.sqrt((a_ + 1 / a_) * (1 / slope - 1) + 2)
        sa = 2 * np.sqrt(a_) * alpha
        b = np.array([a_ * ((a_ + 1) + (a_ - 1) * cos + sa), -2 * a_ * ((a_ - 1) + (a_ + 1) * cos),
                      a_ * ((a_ + 1) + (a_ - 1) * cos - sa)])
        a = np.array([(a_ + 1) - (a_ - 1) * cos + sa, 2 * ((a_ - 1) - (a_ + 1) * cos), (a_ + 1) - (a_ - 1) * cos - sa])
        self.b, self.a = b / a[0], a / a[0]
        self.state = lfilter_zi(self.b, self.a) * 0.0

    def push(self, samples: np.ndarray) -> np.ndarray:
        if not self.active or not len(samples):
            return samples
        from scipy.signal import lfilter
        out, self.state = lfilter(self.b, self.a, np.asarray(samples, dtype=np.float64), zi=self.state)
        return out.astype(np.float32)
