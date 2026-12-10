# True Kafka TTS

> **by TJX** · [github.com/T-J-X/True-Kafka-TTS](https://github.com/T-J-X/True-Kafka-TTS)

![True Kafka TTS](install/assets/kafka_hero.png)

A neural Windows SAPI 5 voice of Kafka (Honkai: Star Rail) built for World of Warcraft and the **[Spoken Players - Chat TTS](https://www.curseforge.com/wow/addons/spoken-players-chat-tts)** addon. Powered by **Qwen3-TTS-12Hz-1.7B-Base** on your NVIDIA GPU with an automatic **Piper** CPU fallback (`en_US-kafka-medium.onnx`), a native 64-bit **Rust SAPI 5 bridge**, per-PC Authenticode signing, an interactive graphical installer, and a live system tray helper.

---

## One-Line Install (Windows 10 / 11)

Open **PowerShell**, paste this line, and press Enter:

```powershell
irm https://raw.githubusercontent.com/T-J-X/True-Kafka-TTS/main/get-kafka.ps1 | iex
```

It downloads the latest release kit (resuming automatically if your connection drops), checks every part's SHA-256, unpacks to `%LOCALAPPDATA%\KafkaKit`, and launches the interactive **True Kafka TTS** installer. Re-running the same line updates an existing install.

### From a local checkout
Double-click `install\Install.cmd` (allow Administrator rights when prompted). It handles Python, PyTorch (CUDA 12.8), `faster-qwen3-tts`, `piper-tts`, `pystray`, Qwen3-TTS 1.7B, per-PC code signing, 64-bit SAPI registration, logon scheduled tasks, and a live voice test.

---

## Architecture

```text
WoW / Spoken Players ──SAPI 5──▶ kafka_sapi.dll (Rust, Signed) ──HTTP 127.0.0.1:41729──▶ Local Supervisor
  "Spoken Players Kafka"              bridge/ (64-bit COM)         streams 24 kHz PCM      ├─ 1. Qwen3-TTS 1.7B (GPU, ~150 ms)
                                                                                            └─ 2. Kafka Piper ONNX (CPU, instant)
                                      └─ if server is down (>6s) ──▶ Windows / Voicepack backup (auto-wakes server)
```

- **Rust SAPI 5 Bridge (`bridge/`):** 64-bit COM engine (`ISpTTSEngine` + `ISpObjectWithToken`) registered under `HKLM\SOFTWARE\Microsoft\Speech\Voices\Tokens\SpokenPlayers_kafka`. Strips `{sp:N}` speaker prefixes, caches `spmap:` group voice maps silently, routes `spwho:` hidden boss-fight lines to muted/other voices, and wakes the server on volume-0 warm-ups.
- **Per-PC Code Signing (`install/common.ps1`):** WoW silently mutes unsigned SAPI engines. During installation, a unique RSA-3072 SHA-256 certificate is created for that PC, trusted in `LocalMachine\Root` and `TrustedPublisher`, used to sign `kafka_sapi.dll` and the helper PowerShell scripts, and its private key is deleted immediately.
- **Three-Tier Fallback (`server/kafkatts/supervisor.py`):**
  1. **Green — Qwen3-TTS 1.7B (GPU):** full neural voice cloning from `refs/kafka_ref_clean.wav`, streaming 24 kHz PCM with CUDA graphs (`faster-qwen3-tts`), prosody pacing, and a 64 MB phrase cache for repeated raid callouts.
  2. **Amber — Kafka Piper ONNX (CPU):** bundled in `piper/en_US-kafka-medium.onnx`; speaks instantly while Qwen3-TTS warms up after PC logon (1–8 min) or if the GPU hits an error.
  3. **Red — Windows / Voicepack Backup:** handled inside the Rust bridge when the server isn't running yet, while auto-starting the server in the background.
- **System Tray & Setup Guide (`install/kafka_tray.py`, `install/tutorial.html`):** starts automatically at Windows logon with a custom Kafka avatar icon + status ring (Red = offline, Amber = Piper CPU backup, Green/Blue/Purple = full Qwen3-TTS ready), personalized status messages with warmup ETA, interactive voice test console, Kafka Doctor, and an offline setup guide.

---

## Using in World of Warcraft

1. Install **[Spoken Players - Chat TTS](https://www.curseforge.com/wow/addons/spoken-players-chat-tts)** from CurseForge (and optionally the [Spoken Players Voicepack](https://spokenplayers.sahnet.ee) *before* installing True Kafka TTS).
2. Close and restart WoW after installation (WoW scans Windows SAPI voices only at launch).
3. Type `/sp` in chat and select **`Spoken Players Kafka`** (also available in `Esc → Options → Accessibility → Text to Speech`).
4. Edit pronunciations live without restarting in `C:\Program Files\KafkaTTS\server\lexicon.txt` (e.g., `Louis = Louie`).

### Testing without WoW
```powershell
powershell -ExecutionPolicy Bypass -File "C:\Program Files\KafkaTTS\simulate-wow.ps1"
```

---

## Development & Tests

- **Rust bridge:** `cd bridge && cargo test`
- **Python server & tray:** `cd server && python -m pytest` and `python -m pytest install/tests tools/tests`
- **Windows SAPI end-to-end smoke test (Admin):** `powershell -ExecutionPolicy Bypass -File bridge\tests\sapi_smoke.ps1 -Dll bridge\dist\kafka_sapi.dll`
- **Build full offline release kit:** GitHub Actions → **"Build the full kit"** → Run workflow (`.github/workflows/kit.yml`)

---

## Credits

- **Qwen3-TTS** (`Qwen/Qwen3-TTS-12Hz-1.7B-Base`) & `faster-qwen3-tts` — primary GPU neural voice engine
- **Piper** (`piper-tts`) — fast CPU ONNX fallback voice
- **Spoken Players - Chat TTS** — World of Warcraft chat TTS addon & SAPI voice protocol
