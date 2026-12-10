"""A tiny, randomly initialised Qwen3-TTS custom_voice model with a tiny 12 Hz speech decoder,
built from code (no downloads), for testing the streaming path on CPU.

The layer sizes are small, but the structure is the real one: the talker with its sub-talker,
the prompt layout of `generate`, and a decoder with the real upsampling (1920 samples a frame)
and the real 72-frame attention window.
"""

from __future__ import annotations

import torch

TEXT_VOCAB = 151936
SPEAKER_ID = 3000


def tiny_tts(seed: int = 0, kind: str = "custom_voice"):
    """kind: "custom_voice" (a fine-tuned speaker "kafka") or "base" (voice cloning)."""
    from qwen_tts.core.models.configuration_qwen3_tts import Qwen3TTSConfig
    from qwen_tts.core.models.modeling_qwen3_tts import Qwen3TTSForConditionalGeneration
    from qwen_tts.core.tokenizer_12hz.configuration_qwen3_tts_tokenizer_v2 import Qwen3TTSTokenizerV2Config
    from qwen_tts.core.tokenizer_12hz.modeling_qwen3_tts_tokenizer_v2 import Qwen3TTSTokenizerV2Model
    from qwen_tts.inference.qwen3_tts_model import Qwen3TTSModel

    torch.manual_seed(seed)
    talker = dict(
        vocab_size=3072, hidden_size=64, intermediate_size=128, num_hidden_layers=2, num_attention_heads=4,
        num_key_value_heads=2, head_dim=16, text_hidden_size=64, text_vocab_size=TEXT_VOCAB, num_code_groups=16,
        rope_scaling={"type": "default", "mrope_section": [4, 2, 2], "interleaved": True},
        codec_eos_token_id=2150, codec_think_id=2154, codec_nothink_id=2155, codec_think_bos_id=2156,
        codec_think_eos_id=2157, codec_pad_id=2148, codec_bos_id=2149,
        spk_id={"kafka": SPEAKER_ID}, spk_is_dialect={"kafka": False}, codec_language_id={"english": 2050},
        code_predictor_config=dict(vocab_size=2048, hidden_size=32, intermediate_size=64, num_hidden_layers=1,
                                   num_attention_heads=2, num_key_value_heads=1, head_dim=16,
                                   num_code_groups=16, layer_types=["full_attention"]),
    )
    config = Qwen3TTSConfig(talker_config=talker, tokenizer_type="qwen3_tts_tokenizer_12hz",
                            tts_model_size="1b7", tts_model_type=kind,
                            speaker_encoder_config={"enc_dim": 64, "enc_channels": [32, 32, 32, 32, 96],
                                                    "enc_attention_channels": 16, "enc_se_channels": 16,
                                                    "sample_rate": 24000})
    model = Qwen3TTSForConditionalGeneration(config).eval()

    tok_config = Qwen3TTSTokenizerV2Config(decoder_config=dict(
        codebook_size=2048, codebook_dim=32, hidden_size=32, latent_dim=32, num_attention_heads=2,
        num_key_value_heads=2, head_dim=16, intermediate_size=64, num_hidden_layers=2, decoder_dim=32,
        sliding_window=72))
    speech = Qwen3TTSTokenizerV2Model(tok_config).eval()
    # Its own init leaves the output layer at zero (silence), which would make every audio
    # comparison pass trivially: give every weight a random value instead.
    with torch.no_grad():
        for name, param in speech.decoder.named_parameters():
            if "alpha" in name or "beta" in name:  # SnakeBeta's log-scale parameters: about 1
                param.uniform_(-0.1, 0.1)
            elif param.dim() > 1:
                param.normal_(0.0, 0.7 / param[0].numel() ** 0.5)
            else:
                param.normal_(0.0, 0.01)

    class SpeechTokenizer:  # the part of qwen_tts's Qwen3TTSTokenizer the server uses
        def __init__(self, inner):
            self.model = inner
            self.device = torch.device("cpu")

        def decode(self, items):
            codes = torch.nn.utils.rnn.pad_sequence([i["audio_codes"] for i in items], batch_first=True,
                                                    padding_value=-1)
            wavs = self.model.decode(codes, return_dict=True).audio_values
            return [w.float().numpy() for w in wavs], 24000

    model.load_speech_tokenizer(SpeechTokenizer(speech))
    model.load_generate_config({"do_sample": False, "subtalker_dosample": False, "repetition_penalty": 1.0})

    class Processor:  # character ids stand in for the text tokenizer
        def __call__(self, text, return_tensors="pt", padding=True):
            ids = [100 + (ord(ch) % 50000) for ch in text]
            return {"input_ids": torch.tensor([ids], dtype=torch.long)}

    return Qwen3TTSModel(model=model, processor=Processor(), generate_defaults=model.generate_config)
