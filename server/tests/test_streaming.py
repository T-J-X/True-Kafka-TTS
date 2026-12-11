"""The streaming path against qwen_tts's own, on a tiny random model (CPU, no downloads)."""

import os

import numpy as np
import pytest

if os.environ.get("KAFKA_TTS_REQUIRE_QWEN"):  # CI: a missing qwen_tts is a failure, not a skip
    import qwen_tts  # noqa: F401
else:
    pytest.importorskip("qwen_tts")

from kafkatts.pacing import Pacer  # noqa: E402
from kafkatts.streaming import Cancelled, StreamingDecoder, stream_line, stream_line_fast, whole_line  # noqa: E402
from tiny_qwen import tiny_tts  # noqa: E402

TEXT = "Hello there, this is a streaming test of the bridge."


@pytest.fixture(scope="module")
def tts():
    return tiny_tts()


def decoder_of(tts, attn=72, conv=8):
    return StreamingDecoder(tts.model.speech_tokenizer.model.decoder, attn_context=attn, conv_context=conv)


def run_stream(tts, decoder, max_frames, chunk_frames=4, first_frames=3):
    chunks = []
    pacer = Pacer(est_frames=20, prior_speed=10.0, first_frames=first_frames)
    stats = stream_line(tts, TEXT, "kafka", chunks.append, pacer, decoder, chunk_frames=chunk_frames,
                        max_frames=max_frames)
    return chunks, stats


def test_stream_equals_whole_line_with_full_context(tts):
    reference = whole_line(tts, TEXT, "kafka", max_frames=60)
    chunks, stats = run_stream(tts, decoder_of(tts, attn=10_000, conv=10_000), max_frames=60)
    audio = np.concatenate(chunks)
    assert stats.frames * 1920 == len(audio) == len(reference)
    assert len(chunks) > 5  # it really came in pieces
    assert np.sqrt(np.mean(reference ** 2)) > 1e-3  # not silence: the comparison means something
    np.testing.assert_allclose(audio, reference, atol=1e-6)


def test_stream_with_default_context_matches_within_window(tts):
    # Shorter than the 72-frame window: the default contexts see everything that matters.
    reference = whole_line(tts, TEXT, "kafka", max_frames=60)
    chunks, _ = run_stream(tts, decoder_of(tts), max_frames=60)
    np.testing.assert_allclose(np.concatenate(chunks), reference, atol=1e-6)


def test_long_line_default_context_is_close(tts):
    # Past the window, the transformer sees 72 frames back instead of everything: upstream's
    # chunked_decode makes the same cut (with 25). The difference must stay small.
    reference = whole_line(tts, TEXT, "kafka", max_frames=200)
    chunks, stats = run_stream(tts, decoder_of(tts), max_frames=200)
    audio = np.concatenate(chunks)
    assert len(audio) == len(reference) == stats.frames * 1920
    assert relative_error(audio, reference) < 1e-4


def test_too_little_convolution_context_is_caught(tts):
    # The check above can see a context cut: 2 frames is too few for the convolutions.
    reference = whole_line(tts, TEXT, "kafka", max_frames=120)
    chunks, _ = run_stream(tts, decoder_of(tts, conv=2), max_frames=120)
    assert relative_error(np.concatenate(chunks), reference) > 1e-3


def relative_error(audio, reference):
    return float(np.sqrt(np.mean((audio - reference) ** 2)) / (np.sqrt(np.mean(reference ** 2)) + 1e-12))


def test_line_that_hits_the_cap_is_reported(tts):
    # The random model never says its stop code: every line runs into the cap.
    _, stats = run_stream(tts, decoder_of(tts), max_frames=40)
    assert stats.frames == 39 and not stats.stopped


def test_hangup_stops_generation_before_any_audio(tts):
    calls = []

    def alive():
        calls.append(1)
        return len(calls) < 5

    pacer = Pacer(est_frames=200, prior_speed=0.1)  # would hold back nearly everything
    with pytest.raises(Cancelled):
        stream_line(tts, TEXT, "kafka", lambda wav: None, pacer, decoder_of(tts), max_frames=200, alive=alive)
    assert len(calls) == 5


def test_first_audio_comes_after_first_frames(tts):
    chunks, stats = run_stream(tts, decoder_of(tts), max_frames=40, first_frames=3, chunk_frames=4)
    assert len(chunks[0]) == 3 * 1920
    assert all(len(c) == 4 * 1920 for c in chunks[1:-1])


def test_cancel_stops_generation_and_removes_hook(tts):
    seen = []

    def emit(wav):
        seen.append(len(wav))
        if len(seen) == 2:
            raise Cancelled()

    pacer = Pacer(est_frames=20, prior_speed=10.0)
    with pytest.raises(Cancelled):
        stream_line(tts, TEXT, "kafka", emit, pacer, decoder_of(tts), max_frames=200)
    assert len(seen) == 2
    assert not tts.model.talker._forward_hooks


def test_slow_generation_holds_back_first_audio(tts):
    # A pacer that believes generation runs at half real time holds most of the line back.
    pacer = Pacer(est_frames=40, prior_speed=0.5, first_frames=3)
    chunks = []
    stats = stream_line(tts, TEXT, "kafka", chunks.append, pacer, decoder_of(tts), max_frames=40)
    # The live speed on CPU is far above 0.5x, so the hold shrinks once frames come in, but the
    # first chunk must still be bigger than the minimum.
    assert len(chunks[0]) >= 4 * 1920
    assert sum(len(c) for c in chunks) == stats.frames * 1920


class FakeFast:
    """Stands in for a FasterQwen3TTS: the fast path's plumbing without its CUDA graphs."""

    predictor_graph = talker_graph = None

    def __init__(self):
        self.prepared = None

    def _prepare_generation_custom(self, **kwargs):
        self.prepared = kwargs
        return (None,) * 7


def codes_of(tts, max_frames):
    """The frames qwen_tts itself generates for TEXT (greedy in the tiny model)."""
    model = tts.model
    input_ids = tts._tokenize_texts([tts._build_assistant_text(TEXT)])
    codes, _ = model.generate(input_ids=input_ids, instruct_ids=[None], languages=["Auto"], speakers=["kafka"],
                              non_streaming_mode=True, **tts._merge_generate_kwargs(max_new_tokens=max_frames))
    return codes[0]


def test_fast_path_plumbing_gives_the_same_audio(tts):
    codes = codes_of(tts, 60)
    seen = {}

    def frame_source(*args, **kwargs):
        seen.update(kwargs)
        for frame in codes:  # one frame per chunk, as chunk_size=1 gives
            yield frame.unsqueeze(0), {}

    fast = FakeFast()
    chunks = []
    stats = stream_line_fast(fast, TEXT, "kafka", chunks.append, Pacer(est_frames=20, prior_speed=10.0),
                             decoder_of(tts), max_frames=60, frame_source=frame_source,
                             sampling={"temperature": 0.9, "top_k": 50, "subtalker_top_k": 7, "do_sample": True})
    assert fast.prepared == {"text": TEXT, "language": "Auto", "speaker": "kafka", "instruct": None,
                             "non_streaming_mode": True}
    assert seen == {"max_new_tokens": 60, "chunk_size": 1, "temperature": 0.9, "top_k": 50, "do_sample": True}
    reference = whole_line(tts, TEXT, "kafka", max_frames=60)
    np.testing.assert_allclose(np.concatenate(chunks), reference, atol=1e-6)
    assert stats.frames == len(codes) and stats.stopped  # 59 frames is under its cap of 60


def test_fast_path_hangup_closes_the_loop(tts):
    closed = []

    def frame_source(*args, **kwargs):
        try:
            for frame in codes_of(tts, 40):
                yield frame.unsqueeze(0), {}
        finally:
            closed.append(True)

    calls = []

    def alive():
        calls.append(1)
        return len(calls) < 3

    with pytest.raises(Cancelled):
        stream_line_fast(FakeFast(), TEXT, "kafka", lambda wav: None, Pacer(est_frames=20), decoder_of(tts),
                         max_frames=40, frame_source=frame_source, alive=alive)
    assert closed == [True]


# ---- Voice cloning (the Base model and a reference clip) ----------------------------------------

REF_TEXT = "Before I joined the Stellaron Hunters, I barely saw the same person twice."


@pytest.fixture(scope="module")
def base_tts():
    return tiny_tts(kind="base")


def clone_prompt(icl=True):
    """A voice-clone prompt as create_voice_clone_prompt() makes it, without running the speech
    tokenizer's encoder: the reference clip's codes and speaker embedding, made up."""
    import torch
    from qwen_tts.inference.qwen3_tts_model import VoiceClonePromptItem
    g = torch.Generator().manual_seed(7)
    return [VoiceClonePromptItem(
        ref_code=torch.randint(0, 2048, (30, 16), generator=g) if icl else None,
        ref_spk_embedding=torch.randn(64, generator=g),
        x_vector_only_mode=not icl, icl_mode=icl, ref_text=REF_TEXT if icl else None)]


@pytest.mark.parametrize("icl", [True, False])
def test_clone_stream_equals_generate_voice_clone(base_tts, icl):
    prompt = clone_prompt(icl)
    wavs, _ = base_tts.generate_voice_clone(text=TEXT, language="Auto", voice_clone_prompt=prompt, max_new_tokens=60)
    reference = np.asarray(wavs[0], dtype=np.float32)
    chunks = []
    stats = stream_line(base_tts, TEXT, None, chunks.append, Pacer(est_frames=20, prior_speed=10.0),
                        decoder_of(base_tts, attn=10_000, conv=10_000), max_frames=60, clone=prompt)
    audio = np.concatenate(chunks)
    assert len(audio) == len(reference) == stats.frames * 1920
    assert np.sqrt(np.mean(reference ** 2)) > 1e-3
    np.testing.assert_allclose(audio, reference, atol=1e-6)


def test_clone_with_default_context_is_close(base_tts):
    prompt = clone_prompt()
    wavs, _ = base_tts.generate_voice_clone(text=TEXT, language="Auto", voice_clone_prompt=prompt, max_new_tokens=200)
    chunks = []
    stream_line(base_tts, TEXT, None, chunks.append, Pacer(est_frames=20, prior_speed=10.0), decoder_of(base_tts),
                max_frames=200, clone=prompt)
    assert relative_error(np.concatenate(chunks), np.asarray(wavs[0], dtype=np.float32)) < 1e-4


class FakeFastClone(FakeFast):
    def _prepare_generation(self, **kwargs):
        self.prepared = kwargs
        return (None,) * 7 + (kwargs["voice_clone_prompt"][0].ref_code,)


def test_fast_clone_plumbing(base_tts):
    from kafkatts.streaming import clone_inputs
    prompt = clone_prompt()
    voice_clone_prompt, ref_ids, prefix = clone_inputs(base_tts, prompt)
    input_ids = base_tts._tokenize_texts([base_tts._build_assistant_text(TEXT)])
    codes, _ = base_tts.model.generate(input_ids=input_ids, languages=["Auto"], ref_ids=ref_ids,
                                       voice_clone_prompt=voice_clone_prompt, non_streaming_mode=False,
                                       **base_tts._merge_generate_kwargs(max_new_tokens=60))

    def frame_source(*args, **kwargs):
        for frame in codes[0]:
            yield frame.unsqueeze(0), {}

    fast = FakeFastClone()
    chunks = []
    stream_line_fast(fast, TEXT, None, chunks.append, Pacer(est_frames=20, prior_speed=10.0), decoder_of(base_tts),
                     max_frames=60, frame_source=frame_source, clone=prompt)
    assert fast.prepared["language"] == "Auto" and fast.prepared["non_streaming_mode"] is False
    assert fast.prepared["ref_text"] == REF_TEXT and fast.prepared["voice_clone_prompt"] is prompt
    wavs, _ = base_tts.generate_voice_clone(text=TEXT, language="Auto", voice_clone_prompt=prompt, max_new_tokens=60)
    np.testing.assert_allclose(np.concatenate(chunks), np.asarray(wavs[0], dtype=np.float32), atol=1e-6)


def ready_backend(tts, ref_audio=None, ref_text=None, prompt=None):
    from kafkatts.backends import QwenBackend
    backend = QwenBackend("tiny", ref_audio=ref_audio, ref_text=ref_text, engine="hf")
    if prompt is not None:
        tts.create_voice_clone_prompt = lambda **kw: prompt  # no speech tokenizer encoder in the tiny model
    backend._prepare_voice(tts)
    backend.tts, backend.decoder, backend.state = tts, decoder_of(tts), "ready"
    return backend


def test_backend_says_lines_in_the_cloned_voice(base_tts):
    prompt = clone_prompt()
    backend = ready_backend(base_tts, ref_audio="ref.wav", ref_text=REF_TEXT, prompt=prompt)
    assert backend.clone is prompt and "cloning" in backend.name
    chunks = []
    stats = backend.say("A line for the raid.", chunks.append)
    assert stats["frames"] > 0 and sum(len(c) for c in chunks) == stats["frames"] * 1920


def test_backend_refuses_mismatched_models(tts, base_tts):
    with pytest.raises(ValueError, match="needs a Base model"):
        ready_backend(tts, ref_audio="ref.wav", ref_text=REF_TEXT)
    with pytest.raises(ValueError, match="give it a reference clip"):
        ready_backend(base_tts)
    assert ready_backend(tts).clone is None  # the fine-tuned speaker "kafka"


def test_seed_makes_a_line_come_out_the_same(base_tts):
    prompt = clone_prompt()
    backend = ready_backend(base_tts, ref_audio="ref.wav", ref_text=REF_TEXT, prompt=prompt)
    # The sampling, stated in full rather than left to the default preset ("consistent", which narrows
    # top-k/top-p): what is under test is the seed, so the sampling is wide open and the same every take.
    backend.consistency = "expressive"
    backend.gen_overrides = {"do_sample": True, "subtalker_dosample": True, "temperature": 1.5,
                             "top_k": 50, "top_p": 1.0, "subtalker_top_k": 50, "subtalker_top_p": 1.0}
    # The codes the talker samples, frame by frame: the seed decides these. The audio alone is a weak
    # witness here, because the tiny random decoder moves the waveform only about 1e-3 per changed code.
    import torch
    from kafkatts.streaming import _talker_frames
    codes = []
    handle = base_tts.model.talker.register_forward_hook(
        lambda _m, _a, out: codes[-1].append(_talker_frames(out)[0].clone()) if _talker_frames(out) is not None else None)

    def take():
        codes.append([])
        chunks = []
        backend.say("A line for the raid.", chunks.append)
        return np.concatenate(chunks), torch.stack(codes[-1])

    try:
        takes = [take(), take()]
        backend.seed = -1
        other, other_codes = take()
    finally:
        handle.remove()
    # Same seed: the same codes; the audio only differs by rounding where the chunks fall (they follow timing).
    assert torch.equal(takes[0][1], takes[1][1])
    assert len(takes[0][0]) == len(takes[1][0])
    np.testing.assert_allclose(takes[0][0], takes[1][0], atol=1e-5)
    # No seed: other codes, and audio that differs far beyond that rounding.
    assert other_codes.shape != takes[0][1].shape or not torch.equal(other_codes, takes[0][1])
    assert len(other) != len(takes[0][0]) or np.abs(other - takes[0][0]).max() > 1e-4
