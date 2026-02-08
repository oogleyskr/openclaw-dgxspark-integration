# OpenClaw DGX Spark Integration

Integration of OpenClaw AI agent runtime with NVIDIA DGX Spark (GB10 Grace Blackwell) for local LLM inference.

## Hardware

- **Device:** NVIDIA DGX Spark (GB10 Grace Blackwell)
- **Architecture:** ARM64 (aarch64)
- **Memory:** 128GB unified LPDDR5x
- **GPU:** Blackwell, 6144 CUDA cores, compute capability 12.1
- **Network:** SSH accessible at 10.0.0.109

## Current Setup

### llama.cpp Server
- **Model:** Qwen3-Coder-Next 80B MoE (Q4_K_M GGUF format, 46GB)
- **Draft Model:** Qwen2.5-0.5B (Q4_K_M GGUF, 397MB)
- **Speculative Decoding:** Enabled
- **Performance:** ~39 tok/s with spec decoding
- **Context Window:** 32,768 tokens
- **Server:** llama-server on port 8000

### OpenClaw
- **Config:** `~/.openclaw/openclaw.json`
- **Model Endpoint:** http://localhost:8001/v1 (SSH tunnel from DGX)
- **Bot:** BillBot (Discord + Telegram)

## Repository Structure

```
.
├── configs/           # OpenClaw and server configurations
├── scripts/           # Setup and deployment scripts
├── docs/              # Documentation and guides
├── backups/           # Configuration backups
└── README.md          # This file
```

## Quick Start

### SSH Tunnel
```bash
ssh -i ~/.ssh/nvsync.key -f -N -L 8001:localhost:8000 mferry@10.0.0.109
```

### Start llama-server (on DGX)
```bash
~/llama.cpp/build/bin/llama-server \
  --model ~/models/qwen3-coder-next/Qwen3-Coder-Next-Q4_K_M-00001-of-00004.gguf \
  --model-draft ~/models/qwen3-1.7b-draft/qwen2.5-0.5b-q4_k_m.gguf \
  --host 0.0.0.0 --port 8000 --ctx-size 32768 \
  --n-gpu-layers 999 --n-gpu-layers-draft 999 \
  --draft-max 16 --draft-min 8
```

### Restart OpenClaw Gateway
```bash
openclaw gateway restart
```

## History

- Tried vLLM (33 tok/s baseline, AWQ 4-bit)
- Attempted SGLang for EAGLE3 (Docker compatibility issues)
- **Current:** llama.cpp with speculative decoding (39+ tok/s)

## Next Steps

- Fine-tune spec decoding parameters for higher speedup
- Test EAGLE3-specific draft models
- Optimize context caching strategies
