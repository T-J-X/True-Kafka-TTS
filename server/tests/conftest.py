import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
sys.path.insert(0, str(HERE))

try:  # qwen_tts imports torchaudio for its 25 Hz tokenizer; the server never uses it
    import torchaudio  # noqa: F401
except Exception:  # noqa: BLE001
    sys.path.insert(0, str(HERE / "_stubs"))
