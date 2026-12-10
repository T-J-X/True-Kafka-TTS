"""Curated Kafka voice model catalog, active-model persistence, and Hugging Face downloader.

All models clone directly from the bundled Kafka reference clip (refs/kafka_ref_clean.wav + .txt),
require zero Hugging Face login/tokens, and run inside the existing venv with zero extra installs.
User-downloaded models are stored in %LOCALAPPDATA%\\KafkaTTS\\models\\ (writable without admin).
"""

from __future__ import annotations

import json
import logging
import os
import shutil
import threading
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Optional

log = logging.getLogger("kafkatts")


@dataclass(frozen=True)
class ModelSpec:
    id: str
    name: str
    badge: str
    tagline: str
    repo: str
    backend: str                    # "qwen" or "luxtts"
    folder_name: str
    size_gb: float
    vram_gb: float
    speed_hint: str
    files: tuple[str, ...]          # empty tuple = download whole HuggingFace repo via snapshot_download
    required_files: tuple[str, ...] # files that prove the local folder is complete


CATALOG: tuple[ModelSpec, ...] = (
    ModelSpec(
        id="qwen-1.7b",
        name="Qwen3-TTS 1.7B",
        badge="HERO QUALITY",
        tagline="Richest Kafka likeness and emotional delivery (bundled default).",
        repo="Qwen/Qwen3-TTS-12Hz-1.7B-Base",
        backend="qwen",
        folder_name="Qwen--Qwen3-TTS-12Hz-1.7B-Base",
        size_gb=4.5,
        vram_gb=4.2,
        speed_hint="1.7x RT",
        files=(),
        required_files=("config.json", "model.safetensors"),
    ),
    ModelSpec(
        id="qwen-0.6b",
        name="Qwen3-TTS 0.6B",
        badge="HALF VRAM",
        tagline="Same Qwen neural voice at half the GPU memory for 8 GB cards.",
        repo="Qwen/Qwen3-TTS-12Hz-0.6B-Base",
        backend="qwen",
        folder_name="Qwen--Qwen3-TTS-12Hz-0.6B-Base",
        size_gb=2.4,
        vram_gb=2.2,
        speed_hint="1.7x RT",
        files=(),
        required_files=("config.json", "model.safetensors"),
    ),
    ModelSpec(
        id="luxtts",
        name="LuxTTS Turbo",
        badge="ULTRA FAST",
        tagline="Instant 4-step Kafka (~300 ms, tiny VRAM, zero WoW stutter).",
        repo="YatharthS/LuxTTS",
        backend="luxtts",
        folder_name="YatharthS--LuxTTS",
        size_gb=0.6,
        vram_gb=0.5,
        speed_hint="6-9x RT",
        files=("config.json", "tokens.txt", "model.pt", "vocoder/vocos.bin"),
        required_files=("config.json", "tokens.txt", "model.pt", "vocoder/vocos.bin"),
    ),
)

CATALOG_BY_ID: dict[str, ModelSpec] = {m.id: m for m in CATALOG}


def get_spec(model_id: str) -> Optional[ModelSpec]:
    return CATALOG_BY_ID.get(str(model_id or "").strip().lower())


def is_complete(folder: Path, spec: ModelSpec) -> bool:
    if not folder.is_dir():
        return False
    for rel in spec.required_files:
        p = folder / rel
        if not p.is_file() or p.stat().st_size <= 0:
            return False
    return True


class ModelManager:
    """Tracks installed models, persists the active choice, and downloads models from Hugging Face."""

    def __init__(self, state_dir: Path, bundled_checkpoint: Optional[Path] = None,
                 bundled_models_dir: Optional[Path] = None) -> None:
        self.state_dir = Path(state_dir)
        self.models_dir = self.state_dir / "models"
        self.state_file = self.state_dir / "active-model.json"
        self.bundled_checkpoint = Path(bundled_checkpoint) if bundled_checkpoint else None
        self.bundled_models_dir = Path(bundled_models_dir) if bundled_models_dir else (
            self.bundled_checkpoint.parent if self.bundled_checkpoint and self.bundled_checkpoint.is_dir() else None
        )
        self.lock = threading.Lock()
        self._downloading_id: Optional[str] = None
        self._download_pct: int = 0
        self._download_status: str = ""
        self._download_error: str = ""
        self.active_id: str = self._load_active_id()

    def _load_active_id(self) -> str:
        try:
            if self.state_file.is_file():
                data = json.loads(self.state_file.read_text(encoding="utf-8"))
                mid = str(data.get("model_id") or "").strip().lower()
                spec = get_spec(mid)
                if spec is not None and self.resolve_path(spec) is not None:
                    return spec.id
        except Exception:  # noqa: BLE001
            pass
        return "qwen-1.7b"

    def save_active_id(self, model_id: str) -> None:
        self.active_id = model_id
        try:
            self.state_dir.mkdir(parents=True, exist_ok=True)
            tmp = self.state_file.with_suffix(".tmp")
            tmp.write_text(json.dumps({"model_id": model_id}, indent=2), encoding="utf-8")
            os.replace(tmp, self.state_file)
        except OSError:
            pass

    def user_folder(self, spec: ModelSpec) -> Path:
        return self.models_dir / spec.folder_name

    def resolve_path(self, spec: ModelSpec) -> Optional[Path]:
        """Return the local directory for `spec` if completely installed, else None."""
        # 1. Exact bundled checkpoint if this is the default 1.7B model
        if spec.id == "qwen-1.7b" and self.bundled_checkpoint is not None:
            if is_complete(self.bundled_checkpoint, spec):
                return self.bundled_checkpoint
        # 2. Bundled models directory next to install (read-only Program Files)
        if self.bundled_models_dir is not None:
            cand = self.bundled_models_dir / spec.folder_name
            if is_complete(cand, spec):
                return cand
        # 3. User-writable models directory (%LOCALAPPDATA%\KafkaTTS\models\)
        user_dir = self.user_folder(spec)
        if is_complete(user_dir, spec):
            return user_dir
        return None

    def is_user_deletable(self, spec: ModelSpec) -> bool:
        if spec.id == self.active_id:
            return False
        user_dir = self.user_folder(spec)
        return user_dir.is_dir()

    def active_spec(self) -> ModelSpec:
        return get_spec(self.active_id) or CATALOG[0]

    def active_checkpoint_and_backend(self) -> tuple[str, str]:
        spec = self.active_spec()
        path = self.resolve_path(spec)
        if path is not None:
            return str(path), spec.backend
        if self.bundled_checkpoint is not None:
            return str(self.bundled_checkpoint), "qwen"
        return spec.repo, spec.backend

    def downloading_summary(self) -> Optional[dict]:
        with self.lock:
            if not self._downloading_id:
                return None
            spec = get_spec(self._downloading_id)
            return {
                "id": self._downloading_id,
                "name": spec.name if spec else self._downloading_id,
                "pct": self._download_pct,
                "status": self._download_status,
            }

    def list_models(self) -> list[dict]:
        with self.lock:
            dl_id = self._downloading_id
            dl_pct = self._download_pct
            dl_status = self._download_status
            dl_err = self._download_error
            active = self.active_id
        out = []
        for spec in CATALOG:
            local = self.resolve_path(spec)
            is_dl = dl_id == spec.id
            out.append({
                "id": spec.id,
                "name": spec.name,
                "badge": spec.badge,
                "tagline": spec.tagline,
                "repo": spec.repo,
                "backend": spec.backend,
                "size_gb": spec.size_gb,
                "vram_gb": spec.vram_gb,
                "speed_hint": spec.speed_hint,
                "installed": local is not None,
                "active": spec.id == active,
                "downloading": is_dl,
                "download_pct": dl_pct if is_dl else (100 if local is not None else 0),
                "download_status": dl_status if is_dl else "",
                "download_error": dl_err if (not is_dl and dl_err and not local) else "",
                "can_delete": (spec.id != active) and self.user_folder(spec).is_dir(),
            })
        return out

    def delete_model(self, model_id: str) -> tuple[bool, str]:
        spec = get_spec(model_id)
        if spec is None:
            return False, f"unknown model '{model_id}'"
        with self.lock:
            if self.active_id == spec.id:
                return False, f"switch away from {spec.name} before deleting it"
            if self._downloading_id == spec.id:
                return False, f"{spec.name} is currently downloading"
        target = self.user_folder(spec)
        if not target.is_dir():
            return False, f"{spec.name} is bundled or not downloaded in user storage"
        try:
            shutil.rmtree(target)
            log.info("deleted downloaded model %s (%s)", spec.id, target)
            return True, f"deleted {spec.name}"
        except OSError as exc:
            return False, f"could not delete {spec.name}: {exc}"

    def start_download(self, spec: ModelSpec, on_ready: Callable[[ModelSpec], None]) -> tuple[bool, str]:
        with self.lock:
            if self._downloading_id is not None:
                if self._downloading_id == spec.id:
                    return True, f"already downloading {spec.name}"
                return False, f"wait for {self._downloading_id} to finish downloading first"
            self._downloading_id = spec.id
            self._download_pct = 1
            self._download_status = f"Connecting to Hugging Face ({spec.repo})..."
            self._download_error = ""

        def worker() -> None:
            try:
                self._download_files(spec)
                with self.lock:
                    self._download_pct = 100
                    self._download_status = f"{spec.name} ready, loading..."
                on_ready(spec)
            except Exception as exc:  # noqa: BLE001
                log.exception("downloading model %s failed", spec.id)
                with self.lock:
                    self._download_error = f"{type(exc).__name__}: {exc}"
                    self._download_status = ""
            finally:
                with self.lock:
                    self._downloading_id = None

        threading.Thread(target=worker, name=f"kafkatts-dl-{spec.id}", daemon=True).start()
        return True, f"downloading {spec.name} from Hugging Face"

    def _download_files(self, spec: ModelSpec) -> Path:
        import urllib.request

        dst = self.user_folder(spec)
        dst.mkdir(parents=True, exist_ok=True)
        # Resolve exact file list & byte sizes from Hugging Face API so we report smooth 0..100% progress.
        api_url = f"https://huggingface.co/api/models/{spec.repo}?blobs=true"
        req = urllib.request.Request(api_url, headers={"User-Agent": "True-Kafka-TTS"})
        with urllib.request.urlopen(req, timeout=20) as resp:
            meta = json.loads(resp.read().decode("utf-8", "replace"))
        siblings = {s["rfilename"]: int(s.get("size") or 0) for s in (meta.get("siblings") or []) if "rfilename" in s}

        if spec.files:
            wanted = list(spec.files)
        else:
            wanted = [name for name in siblings.keys() if not name.startswith(".") and name != "README.md"]

        total_bytes = sum(siblings.get(name, 0) for name in wanted) or int(spec.size_gb * (1024 ** 3))
        done_bytes = 0

        for idx, rel in enumerate(wanted, 1):
            target = dst / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            want_sz = siblings.get(rel, 0)
            if target.is_file() and want_sz > 0 and target.stat().st_size == want_sz:
                done_bytes += want_sz
                pct = max(2, min(98, int(done_bytes * 100 / max(1, total_bytes))))
                with self.lock:
                    self._download_pct = pct
                    self._download_status = f"Verified {rel} ({idx}/{len(wanted)})"
                continue

            url = f"https://huggingface.co/{spec.repo}/resolve/main/{rel}"
            tmp = target.with_suffix(target.suffix + ".part")
            with self.lock:
                self._download_status = f"Downloading {rel} ({idx}/{len(wanted)})"
            file_req = urllib.request.Request(url, headers={"User-Agent": "True-Kafka-TTS"})
            with urllib.request.urlopen(file_req, timeout=60) as resp, open(tmp, "wb") as out:
                while True:
                    chunk = resp.read(1 << 20)
                    if not chunk:
                        break
                    out.write(chunk)
                    done_bytes += len(chunk)
                    pct = max(2, min(98, int(done_bytes * 100 / max(1, total_bytes))))
                    mb_done = done_bytes / (1024 * 1024)
                    mb_tot = total_bytes / (1024 * 1024)
                    with self.lock:
                        self._download_pct = pct
                        self._download_status = f"Downloading {rel} ({mb_done:.0f} / {mb_tot:.0f} MB)"
            os.replace(tmp, target)

        if not is_complete(dst, spec):
            raise RuntimeError(f"download of {spec.name} did not include all required files")
        return dst
