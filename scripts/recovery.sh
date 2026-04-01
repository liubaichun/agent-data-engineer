#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="$SCRIPT_DIR/../state"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/recovery.log"; }

# 自动恢复逻辑
if [ -f "$STATE_DIR/restart_queue.txt" ]; then
    log_info "========== 自动恢复开始 =========="
    > "$STATE_DIR/restart_queue.txt"
    log_info "========== 自动恢复完成 =========="
fi
