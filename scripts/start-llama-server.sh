#!/bin/bash
# DEPRECATED: llama-server is no longer used.
# The inference server is now SGLang (Docker), managed by systemd.
# See start-sglang-server.sh for current usage.
#
# This file is kept for historical reference only.

echo "WARNING: llama-server is no longer used."
echo "The DGX Spark now runs SGLang with gpt-oss-120b."
echo "Use: ./start-sglang-server.sh"
echo "Or directly: ssh -i ~/.ssh/nvsync.key mferry@10.0.0.109 'systemctl --user restart sglang-server'"
exit 1
