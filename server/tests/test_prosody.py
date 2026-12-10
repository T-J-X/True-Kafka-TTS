import numpy as np
import pytest

from kafkatts.prosody import PauseShaper, Prosody

SR = 24000


def tone(ms, amp=0.3):
    t = np.arange(int(SR * ms / 1000)) / SR
    return (amp * np.sin(2 * np.pi * 220 * t)).astype(np.float32)


def silence(ms):
    return np.zeros(int(SR * ms / 1000), dtype=np.float32)


def run(shaper, audio, chunk):
    out = [shaper.push(audio[i:i + chunk]) for i in range(0, len(audio), chunk)]
    return np.concatenate(out + [shaper.flush()])


def runs(audio):
    """Lengths in ms of alternating silent/loud stretches, 10 ms resolution."""
    hop = SR // 100
    loud = [np.abs(audio[i:i + hop]).max() > 0.01 for i in range(0, len(audio), hop)]
    out, cur, n = [], loud[0], 0
    for v in loud:
        if v == cur:
            n += 1
        else:
            out.append(("speech" if cur else "gap", n * 10))
            cur, n = v, 1
    out.append(("speech" if cur else "gap", n * 10))
    return out


LINE = np.concatenate([silence(330), tone(500), silence(100), tone(500), silence(50), tone(400), silence(500)])


@pytest.mark.parametrize("chunk", [7680, 1000, 333, 24000])
def test_shapes_pauses_whatever_the_chunking(chunk):
    out = run(PauseShaper([220], lead_ms=20, tail_ms=120), LINE, chunk)
    assert runs(out) == [("gap", 20), ("speech", 500), ("gap", 220), ("speech", 500), ("gap", 50),
                         ("speech", 400), ("gap", 120)]


def test_only_as_many_pauses_as_asked():
    out = run(PauseShaper([]), LINE, 7680)
    assert runs(out)[2] == ("gap", 100)
    two = np.concatenate([tone(300), silence(100), tone(300), silence(150), tone(300)])
    out = run(PauseShaper([220], lead_ms=0, tail_ms=0), two, 1000)
    assert runs(out) == [("speech", 300), ("gap", 220), ("speech", 300), ("gap", 150), ("speech", 300)]


def test_long_pauses_are_kept_and_counted():
    line = np.concatenate([tone(300), silence(600), tone(300), silence(100), tone(300)])
    out = run(PauseShaper([220], lead_ms=0, tail_ms=0), line, 1000)
    assert runs(out) == [("speech", 300), ("gap", 600), ("speech", 300), ("gap", 100), ("speech", 300)]


def test_silence_only_and_speech_to_the_end():
    assert len(run(PauseShaper([220, 220]), silence(800), 1000)) == 0
    out = run(PauseShaper([], lead_ms=0), np.concatenate([silence(200), tone(305)]), 1000)
    assert len(out) == int(SR * 0.305)  # the last, partial hop of speech is kept


def test_quiet_speech_is_not_a_pause():
    line = np.concatenate([tone(300, 0.3), tone(200, 0.01), tone(300, 0.3)])  # -30 dB, above the -40 dB floor
    out = run(PauseShaper([220], lead_ms=0, tail_ms=0), line, 1000)
    assert len(out) == len(line)


def test_prosody_settings():
    p = Prosody.for_clone()
    assert p.tempo_for("Does that hurt?") == 1.0
    assert p.tempo_for("My homeworld is one of many planets changed by a Stellaron.") == p.tempo < 1
    assert Prosody().tempo_for("x" * 100) == 1.0


@pytest.mark.parametrize("text, expected", [
    ("Wait... what? No, stop it now.", [450, 450, 220]),   # short sentences merged into one piece
    ("Oh, it's a shame... I never got to see it, did I?", [220, 450, 220]),
    ("Pull at 3:30 sharp, ok?", [220]),                    # not the colon in the time
    ("It costs 1,000 gold, or 2.5k.", [220]),              # not the separators in numbers
    ("Pull in 3 - wait for the tank -- then go", [220, 220]),
    ("Wait...", []),                                       # an ending is not a pause inside
    ("Lol!!! ok", [450]),
])
def test_pause_targets(text, expected):
    assert Prosody.for_clone().pause_targets(text) == expected


def test_no_shaping_by_default():
    p = Prosody()
    assert p.pause_targets("Oh, it's a shame. Really.") == []
    line = np.concatenate([silence(330), tone(500), silence(100), tone(500), silence(500)])
    out = run(PauseShaper(p.pause_targets("a, b"), lead_ms=p.lead_ms, tail_ms=p.tail_ms), line, 1000)
    assert len(out) == len(line)  # a fine-tuned voice keeps its own silences


def test_quiet_gap_is_not_a_pause_after_speech():
    # 90 ms at -34 dB between louder speech: below the old absolute floor, above -40 dB of the speech.
    line = np.concatenate([tone(300, 0.3), tone(90, 0.3 * 10 ** (-34 / 20)), tone(300, 0.3)])
    out = run(PauseShaper([220], lead_ms=0, tail_ms=0), line, 1000)
    assert len(out) == len(line)


def test_short_silence_is_not_a_pause():
    line = np.concatenate([tone(250), silence(80), tone(250), silence(120), tone(300)])
    out = run(PauseShaper([220], lead_ms=0, tail_ms=0), line, 1000)
    assert runs(out) == [("speech", 250), ("gap", 80), ("speech", 250), ("gap", 220), ("speech", 300)]


def test_high_shelf_streams_like_one_pass_and_lifts_only_the_top():
    pytest.importorskip("scipy")
    from scipy.signal import lfilter

    from kafkatts.prosody import HighShelf
    rng = np.random.default_rng(0)
    x = rng.standard_normal(SR).astype(np.float32) * 0.1
    whole = HighShelf(6.0)
    expected = lfilter(whole.b, whole.a, x.astype(np.float64)).astype(np.float32)
    shelf = HighShelf(6.0)
    out = np.concatenate([shelf.push(x[i:i + 777]) for i in range(0, len(x), 777)])
    np.testing.assert_allclose(out, expected, atol=1e-6)

    def gain_db(freq):
        t = np.arange(SR) / SR
        s = np.sin(2 * np.pi * freq * t).astype(np.float32)
        y = HighShelf(6.0).push(s)[SR // 2:]
        return 20 * np.log10(np.sqrt(np.mean(y ** 2)) / np.sqrt(np.mean(s[SR // 2:] ** 2)))

    assert abs(gain_db(500)) < 0.2 and abs(gain_db(11500) - 6.0) < 0.5
    off = HighShelf(0.0)
    assert off.push(x) is x
