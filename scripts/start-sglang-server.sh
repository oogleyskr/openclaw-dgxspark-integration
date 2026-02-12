#!/bin/bash
# Manage SGLang server on DGX Spark
# The server runs as a systemd user service (sglang-server.service)
# It auto-starts on boot and auto-restarts on crash (30s delay)

DGX_SSH="ssh -i ~/.ssh/nvsync.key mferry@10.0.0.109"

case "${1:-status}" in
    start)
        echo "Starting SGLang server on DGX Spark..."
        $DGX_SSH "systemctl --user start sglang-server"
        sleep 3
        $DGX_SSH "systemctl --user status sglang-server --no-pager"
        ;;
    stop)
        echo "Stopping SGLang server on DGX Spark..."
        $DGX_SSH "systemctl --user stop sglang-server"
        ;;
    restart)
        echo "Restarting SGLang server on DGX Spark..."
        $DGX_SSH "systemctl --user restart sglang-server"
        sleep 3
        $DGX_SSH "systemctl --user status sglang-server --no-pager"
        ;;
    status)
        $DGX_SSH "systemctl --user status sglang-server --no-pager"
        ;;
    logs)
        $DGX_SSH "tail -${2:-50} /home/mferry/logs/sglang-server.log"
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|status|logs [lines]}"
        echo ""
        echo "  start    - Start the SGLang server"
        echo "  stop     - Stop the SGLang server"
        echo "  restart  - Restart the SGLang server"
        echo "  status   - Show service status (default)"
        echo "  logs N   - Show last N log lines (default: 50)"
        echo ""
        echo "Model: gpt-oss-120b MXFP4 + EAGLE-3 speculative decoding"
        echo "Server: SGLang (Docker: lmsysorg/sglang:spark) on port 8000"
        exit 1
        ;;
esac
