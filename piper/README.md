# Kafka's Piper voice (the fallback)

`en_US-kafka-medium.onnx` and its `.onnx.json` come from the Kafka-Piper project (main at 8daf16e:
epoch 252, 22050 Hz, espeak `en-us`, `length_scale` 1.07, `noise_scale` 0.667, `noise_w` 0.8). Piper
was fine-tuned on lines the Qwen3-TTS clone spoke, so it sounds like her, less finely.

The server speaks with it on the CPU (piper-tts, onnxruntime: no GPU) whenever Qwen3-TTS cannot answer:
while the model loads after logon, after a failed or hung load and while the server waits to try again,
when a line fails on the GPU, and on a PC whose GPU does not work at all. Windows' own voice is only the
bridge's last resort, for when the whole server is down. See `server/kafkatts/supervisor.py`.
