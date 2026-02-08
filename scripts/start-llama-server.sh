#!/bin/bash
# Start llama-server on DGX Spark with speculative decoding
# Run this on the DGX Spark (10.0.0.109)

cd ~

# Stop any existing llama-server
pkill -f llama-server 2>/dev/null
sleep 2

# Start llama-server with spec decoding
nohup ~/llama.cpp/build/bin/llama-server \
  --model ~/models/qwen3-coder-next/Qwen3-Coder-Next-Q4_K_M-00001-of-00004.gguf \
  --model-draft ~/models/qwen3-1.7b-draft/qwen2.5-0.5b-q4_k_m.gguf \
  --host 0.0.0.0 \
  --port 8000 \
  --ctx-size 32768 \
  --n-gpu-layers 999 \
  --n-gpu-layers-draft 999 \
  --draft-max 16 \
  --draft-min 8 \
  > llama-server.log 2>&1 &

echo "llama-server started with PID: $!"
echo "Logs: ~/llama-server.log"
