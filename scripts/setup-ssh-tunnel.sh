#!/bin/bash
# Set up SSH tunnel from local machine to DGX Spark SGLang server
# Note: This is also managed by systemd (dgx-spark-tunnel service)

# Check if tunnel already exists
if pgrep -f "ssh.*8001:localhost:8000.*10.0.0.109" > /dev/null; then
    echo "SSH tunnel already running"
    exit 0
fi

# Create tunnel
ssh -i ~/.ssh/nvsync.key -f -N -L 8001:localhost:8000 mferry@10.0.0.109

echo "SSH tunnel created: localhost:8001 -> DGX:8000 (SGLang server)"
