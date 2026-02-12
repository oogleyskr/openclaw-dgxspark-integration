# OpenClaw DGX Spark Integration

Integration of OpenClaw AI agent runtime with NVIDIA DGX Spark (GB10 Grace Blackwell) for local LLM inference.

## Hardware

- **Device:** NVIDIA DGX Spark (GB10 Grace Blackwell)
- **Architecture:** ARM64 (aarch64)
- **Memory:** 128GB unified LPDDR5x
- **GPU:** Blackwell, 6144 CUDA cores, compute capability 12.1
- **Network:** SSH accessible at 10.0.0.109

## Current Setup

### SGLang Server (Docker)
- **Model:** gpt-oss-120b MXFP4 (~59GB)
- **Draft Model:** EAGLE-3 (0.9B drafting head) for speculative decoding
- **Speculative Decoding:** EAGLE-3, steps=3, topk=1, draft_tokens=4
- **Performance:** 20-27 tok/s with EAGLE-3 speculative decoding
- **Context Window:** 131,072 tokens (128K)
- **Max Output Tokens:** 16,384
- **Reasoning:** Enabled (Harmony format analysis channel)
- **KV Cache:** FP8 (fp8_e5m2), ~500K token capacity
- **Server:** SGLang (Docker: lmsysorg/sglang:spark) on port 8000
- **Tool Calling:** Native OpenAI format (`--tool-call-parser gpt-oss --reasoning-parser gpt-oss`)
- **Patched:** HarmonyParser accepts `<|return|>` as tool call terminator (fixes SGLang PR #10576)
- **Service Management:** systemd user service (`sglang-server.service`)
- **Compat Flags:** supportsStore:false, supportsStrictMode:false, supportsUsageInStreaming:false

### OpenClaw
- **Config:** `~/.openclaw/openclaw.json`
- **Model Endpoint:** http://localhost:8001/v1 (SSH tunnel from DGX)
- **Primary Model:** spark/gpt-oss-120b
- **Bot:** BillBot (Discord + Telegram)

## Repository Structure

```
.
├── configs/           # OpenClaw and server configurations
├── scripts/           # Setup and deployment scripts
└── README.md          # This file
```

## Quick Start

### SSH Tunnel
```bash
# Managed by systemd (dgx-spark-tunnel), or manually:
ssh -i ~/.ssh/nvsync.key -f -N -L 8001:localhost:8000 mferry@10.0.0.109
```

### Start SGLang Server (on DGX)
The SGLang server is managed by systemd and auto-starts on boot:
```bash
# Check status
ssh -i ~/.ssh/nvsync.key mferry@10.0.0.109 "systemctl --user status sglang-server"

# Restart if needed
ssh -i ~/.ssh/nvsync.key mferry@10.0.0.109 "systemctl --user restart sglang-server"

# View logs
ssh -i ~/.ssh/nvsync.key mferry@10.0.0.109 "tail -50 /home/mferry/logs/sglang-server.log"
```

The underlying Docker command (for reference):
```bash
docker run --gpus all --network host \
  -v ~/.cache/huggingface:/root/.cache/huggingface \
  -v /home/mferry/models/eagle3-gptoss:/models/eagle3 \
  -v /home/mferry/tiktoken_encodings:/tiktoken_encodings \
  -v /home/mferry/sglang-patches/harmony_parser.py:/usr/lib/python3/dist-packages/sglang/srt/layers/logits_processor_utils/harmony_parser.py \
  -v /home/mferry/sglang-patches/gpt_oss_detector.py:/usr/lib/python3/dist-packages/sglang/srt/layers/logits_processor_utils/gpt_oss_detector.py \
  lmsysorg/sglang:spark \
  python3 -m sglang.launch_server \
    --model openai/gpt-oss-120b \
    --port 8000 --host 0.0.0.0 \
    --tool-call-parser gpt-oss \
    --reasoning-parser gpt-oss \
    --kv-cache-dtype fp8_e5m2 \
    --mem-fraction-static 0.75 \
    --speculative-algorithm EAGLE \
    --speculative-draft-model-path /models/eagle3 \
    --speculative-num-steps 3 \
    --speculative-eagle-topk 1 \
    --speculative-num-draft-tokens 4
```

### Restart OpenClaw Gateway
```bash
openclaw gateway restart
```

## History

- Tried vLLM (33 tok/s baseline, AWQ 4-bit)
- Attempted SGLang for EAGLE-3 (Docker compatibility issues initially)
- Used llama.cpp with Qwen3-Coder-Next 80B Q4_K_M + speculative decoding (~39 tok/s)
- **Current:** SGLang (Docker) with gpt-oss-120b MXFP4 + EAGLE-3 speculative decoding (20-27 tok/s)
  - Native OpenAI tool calling via Harmony format parsers
  - FP8 KV cache for 500K token capacity
  - 128K context window with aggressive pruning
  - Patched HarmonyParser for `<|return|>` terminator bug (SGLang PR #10576)
  - Managed by systemd with health check timer (5min interval, auto-restart)

## Infrastructure

- **SGLang Server:** systemd user service on DGX (`sglang-server.service`)
- **Health Monitoring:** systemd timer (`sglang-health.timer`) pings /health every 5min, 3 retries before restart
- **Log Rotation:** systemd timer (`logrotate-llama.timer`) daily, 7 days retained, 100MB max
- **SSH Tunnel:** systemd service on WSL2 (`dgx-spark-tunnel`)
- **Linger:** Enabled (services start at boot without login)

## gpt-oss-120b Architecture Notes

The model uses **Harmony format** with special tokens for multi-channel output:
- `<|start|>`, `<|channel|>`, `<|message|>`, `<|call|>`, `<|return|>`
- **Analysis channel:** Reasoning/thinking (mapped to `reasoning_content` by SGLang)
- **Commentary channel:** Tool calls as `commentary to=functions.XXX` (extracted by SGLang tool-call parser)
- **Final channel:** User-facing text response

The HarmonyParser was patched because the model sometimes ends tool calls with `<|return|>` instead of `<|call|>`, which SGLang silently dropped. Patched files are volume-mounted from `/home/mferry/sglang-patches/`.
