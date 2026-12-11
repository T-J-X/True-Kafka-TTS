"""Streaming generation for Qwen3-TTS (12 Hz).

qwen_tts 0.1.1 only returns audio once the whole line is generated. Two things make streaming
possible without changing the model:

1. Frames as they are made. Each generation step of the talker runs its forward pass once and
   returns, in `hidden_states[1]`, the 16 codes of the previous frame (code 0 from the talker,
   codes 1-15 from the sub-talker). A forward hook on the talker sees them step by step, in
   the same order `Qwen3TTSForConditionalGeneration.generate` collects them.

2. Decoding a few frames at a time. The speech tokenizer's decoder is causal: causal
   convolutions and a transformer with causal sliding-window attention (72 frames). Decoding
   the newest frames with enough frames before them as context gives what decoding the whole
   line gives, without waiting for the end. The transformer gets `attn_context` frames of
   context; the convolution stack, whose reach is a few frames, gets `conv_context`.
"""

from __future__ import annotations

import time
from dataclasses import dataclass
from typing import Callable, Optional

import numpy as np
import torch

from .pacing import FRAME_RATE, Cancelled, Pacer


class StreamingDecoder:
    """Decodes code frames [start, end) of a line using the frames before them as context.

    `decoder` is the speech tokenizer's Qwen3TTSTokenizerV2Decoder. Its forward pass is
    repeated here step by step so the transformer and the convolutions can be given
    different amounts of context. With contexts covering the whole line, the result equals
    `decoder(codes)` exactly (tests/test_streaming.py checks this).
    """

    def __init__(self, decoder, attn_context: int = 72, conv_context: int = 8):
        self.decoder = decoder
        self.attn_context = attn_context
        self.conv_context = min(conv_context, attn_context)
        self.upsample = int(decoder.total_upsample)
        self.device = next(decoder.parameters()).device

    @torch.inference_mode()
    def decode(self, codes: torch.Tensor, start: int, end: int) -> torch.Tensor:
        """codes: (frames, 16) for the line so far. Returns float samples for [start, end)."""
        dec = self.decoder
        a = max(0, start - self.attn_context)
        c = max(0, start - self.conv_context)
        x = torch.clamp(codes[a:end].to(self.device), min=0).transpose(0, 1).unsqueeze(0)  # (1, 16, T)
        hidden = dec.quantizer.decode(x)
        hidden = dec.pre_conv(hidden).transpose(1, 2)
        hidden = dec.pre_transformer(inputs_embeds=hidden).last_hidden_state
        hidden = hidden.permute(0, 2, 1)[..., c - a:]
        for blocks in dec.upsample:
            for block in blocks:
                hidden = block(hidden)
        wav = hidden
        for block in dec.decoder:
            wav = block(wav)
        wav = wav.clamp(min=-1, max=1)
        return wav[0, 0, (start - c) * self.upsample:]


@dataclass
class StreamStats:
    frames: int = 0
    first_frame_s: float = 0.0     # request start -> first frame made
    first_audio_s: float = 0.0     # request start -> first audio handed out
    generate_s: float = 0.0        # first frame -> last frame
    stopped: bool = True           # the model ended the line itself (not the frame cap)


def _talker_frames(output) -> Optional[torch.Tensor]:
    hidden = getattr(output, "hidden_states", None)
    if not isinstance(hidden, tuple) or len(hidden) < 2:
        return None
    return hidden[1]


class LineStreamer:
    """What happens to each frame, whichever engine makes it: pacing, decoding, sending, and
    stopping when the client has gone."""

    def __init__(self, emit: Callable[[np.ndarray], None], pacer: Pacer, decoder: StreamingDecoder,
                 chunk_frames: int = 4, alive: Optional[Callable[[], bool]] = None,
                 prefix: Optional[torch.Tensor] = None):
        """prefix: codes decoded before the line as context, never sent (voice cloning: the
        reference clip's, as qwen_tts decodes them in front of the line and cuts them off)."""
        self.prefix = prefix
        self.emit = emit
        self.pacer = pacer
        self.decoder = decoder
        self.chunk_frames = chunk_frames
        self.alive = alive
        self.frames: list[torch.Tensor] = []
        self.stats = StreamStats()
        self.sent = 0
        self.started = False
        self.t0 = time.perf_counter()
        self.t_first: Optional[float] = None
        self.emit_s = 0.0

    def _send_upto(self, end: int) -> None:
        if end <= self.sent:
            return
        codes = torch.stack(self.frames[:end])
        offset = 0
        if self.prefix is not None:
            codes = torch.cat([self.prefix.to(codes.device), codes], dim=0)
            offset = self.prefix.shape[0]
        wav = self.decoder.decode(codes, offset + self.sent, offset + end)
        self.sent = end
        if not self.started:
            self.started = True
            self.stats.first_audio_s = time.perf_counter() - self.t0
        t_emit = time.perf_counter()
        self.emit(wav.float().cpu().numpy())
        self.emit_s += time.perf_counter() - t_emit  # not generation: kept out of the speed

    def push(self, frame: torch.Tensor) -> None:
        """One frame: its 16 codes."""
        if self.alive is not None and not self.alive():
            raise Cancelled()
        self.frames.append(frame.detach())
        now = time.perf_counter()
        if self.t_first is None:
            self.t_first = now
            self.stats.first_frame_s = now - self.t0
        n = len(self.frames)
        if not self.started:
            if self.pacer.ready(n, now - self.t_first - self.emit_s, now - self.t0):
                self._send_upto(n)
        elif n - self.sent >= self.chunk_frames:
            self._send_upto(n)

    def finish(self, cut_off_at: int) -> StreamStats:
        """The rest of the audio. `cut_off_at`: the frame count of a line that ran into the cap."""
        self.stats.frames = len(self.frames)
        self.stats.stopped = len(self.frames) < cut_off_at
        if self.t_first is not None:
            self.stats.generate_s = time.perf_counter() - self.t_first - self.emit_s
        self._send_upto(len(self.frames))
        return self.stats


def clone_inputs(tts, prompt_items) -> tuple[dict, list, Optional[torch.Tensor]]:
    """generate()'s voice-cloning arguments, as qwen_tts's generate_voice_clone() builds them:
    (the prompt dict, the reference transcript's token ids, the reference codes to decode in
    front of the line, or None in x-vector-only mode)."""
    prompt = tts._prompt_items_to_voice_clone_prompt(prompt_items)
    ref_ids = [tts._tokenize_texts([tts._build_ref_text(item.ref_text)])[0] if item.ref_text else None
               for item in prompt_items]
    codes = prompt.get("ref_code")
    prefix = codes[0] if codes and codes[0] is not None and prompt_items[0].icl_mode else None
    return prompt, ref_ids, prefix


def sanitize_hf_gen_kwargs(gen_kwargs: dict) -> dict:
    """Ensure greedy mode (`do_sample=False`) never triggers transformers GenerationConfig warnings."""
    out = dict(gen_kwargs)
    if out.get("do_sample") is False:
        out["temperature"] = 1.0
        out.pop("top_k", None)
        out.pop("top_p", None)
    if out.get("subtalker_dosample") is False:
        out["subtalker_temperature"] = 1.0
        out.pop("subtalker_top_k", None)
        out.pop("subtalker_top_p", None)
    return out


def stream_line(
    tts,
    text: str,
    speaker: Optional[str],
    emit: Callable[[np.ndarray], None],
    pacer: Pacer,
    decoder: StreamingDecoder,
    chunk_frames: int = 4,
    max_frames: int = 600,
    language: str = "Auto",
    gen_overrides: Optional[dict] = None,
    alive: Optional[Callable[[], bool]] = None,
    clone: Optional[list] = None,
) -> StreamStats:
    """Generates `text` with qwen_tts's own generate() and calls emit(float32 samples at 24 kHz)
    as audio becomes ready.

    Either a fine-tuned speaker (`speaker`, the custom_voice prompt with non_streaming_mode, as
    generate_custom_voice() does) or a cloned voice (`clone`: the VoiceClonePromptItems of
    create_voice_clone_prompt(), with generate_voice_clone()'s defaults: streaming text input).

    Generation stops (Cancelled) when `alive()` turns false, checked every frame: the client
    hung up. emit may also raise to stop it.
    """
    model = tts.model
    eos = model.config.talker_config.codec_eos_token_id
    input_ids = tts._tokenize_texts([tts._build_assistant_text(text)])
    if clone is None:
        prompt = dict(instruct_ids=[None], speakers=[speaker], non_streaming_mode=True)
        prefix = None
    else:
        voice_clone_prompt, ref_ids, prefix = clone_inputs(tts, clone)
        prompt = dict(ref_ids=ref_ids, voice_clone_prompt=voice_clone_prompt, non_streaming_mode=False)
    streamer = LineStreamer(emit, pacer, decoder, chunk_frames, alive, prefix=prefix)

    def hook(_module, _args, output):
        ids = _talker_frames(output)
        if ids is None or int(ids[0][0]) == eos:
            return
        streamer.push(ids[0])

    gen_kwargs = sanitize_hf_gen_kwargs(tts._merge_generate_kwargs(max_new_tokens=max_frames, **(gen_overrides or {})))
    handle = model.talker.register_forward_hook(hook)
    try:
        model.generate(input_ids=input_ids, languages=[language], **prompt, **gen_kwargs)
    finally:
        handle.remove()
    # generate() makes at most max_frames codes, the last of which never comes back through the
    # talker: a line that ran into the cap has max_frames - 1 frames.
    return streamer.finish(cut_off_at=max_frames - 1)


SAMPLING_KEYS = ("do_sample", "temperature", "top_k", "top_p", "repetition_penalty")


def stream_line_fast(
    fast,
    text: str,
    speaker: Optional[str],
    emit: Callable[[np.ndarray], None],
    pacer: Pacer,
    decoder: StreamingDecoder,
    chunk_frames: int = 4,
    max_frames: int = 600,
    language: str = "Auto",
    sampling: Optional[dict] = None,
    alive: Optional[Callable[[], bool]] = None,
    frame_source=None,
    clone: Optional[list] = None,
) -> StreamStats:
    """The same, with faster-qwen3-tts's CUDA-graph decode loop (`fast`: a FasterQwen3TTS).

    Its preparation builds the same prompts as qwen_tts (custom voice: non_streaming_mode,
    language Auto, as trained; cloned voice: generate_voice_clone()'s streaming text input) and
    its loop yields the frames one at a time (chunk_size 1); decoding, pacing and stopping stay
    this module's. `frame_source` replaces its loop in tests.
    """
    if frame_source is None:
        from faster_qwen3_tts.streaming import fast_generate_streaming as frame_source
    if clone is None:
        _m, talker, config, embeds, mask, trailing, pad = fast._prepare_generation_custom(
            text=text, language=language, speaker=speaker, instruct=None, non_streaming_mode=True)
        prefix = None
    else:
        _m, talker, config, embeds, mask, trailing, pad, prefix = fast._prepare_generation(
            text=text, ref_text=clone[0].ref_text or "", language=language, non_streaming_mode=False,
            voice_clone_prompt=clone)
    streamer = LineStreamer(emit, pacer, decoder, chunk_frames, alive, prefix=prefix)
    chunks = frame_source(talker, embeds, mask, trailing, pad, config, fast.predictor_graph, fast.talker_graph,
                          max_new_tokens=max_frames, chunk_size=1,
                          **{k: v for k, v in (sampling or {}).items() if k in SAMPLING_KEYS})
    try:
        for chunk, _timing in chunks:
            for frame in chunk:
                streamer.push(frame)
    finally:
        chunks.close()  # stops its loop if a frame raised (Cancelled)
    # Its loop makes at most max_frames frames (it never feeds the stop code back).
    return streamer.finish(cut_off_at=max_frames)


def whole_line(tts, text: str, speaker: Optional[str], language: str = "Auto", max_frames: int = 600,
               clone: Optional[list] = None, gen_overrides: Optional[dict] = None) -> np.ndarray:
    """The non-streaming path (qwen_tts's own), for --no-stream and as a fallback."""
    extra = sanitize_hf_gen_kwargs(gen_overrides) if gen_overrides else {}
    if clone is not None:
        wavs, _ = tts.generate_voice_clone(text=text, language=language, voice_clone_prompt=clone,
                                           max_new_tokens=max_frames, **extra)
    else:
        wavs, _ = tts.generate_custom_voice(text=text, speaker=speaker, language=language, max_new_tokens=max_frames,
                                            **extra)
    return np.asarray(wavs[0], dtype=np.float32)


__all__ = ["Cancelled", "LineStreamer", "StreamingDecoder", "StreamStats", "sanitize_hf_gen_kwargs",
           "stream_line", "stream_line_fast", "whole_line", "FRAME_RATE"]
