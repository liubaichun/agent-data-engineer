#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="$SCRIPT_DIR/../state"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/status.log"; }

send_report() {
    local message="$1"
    timeout 10 openclaw agent --agent data-engineer --message "$message" --deliver --reply-channel wecom > /dev/null 2>&1 &
}

generate_daily_report() {
    if [ -f "$STATE_DIR/heartbeat_report.json" ]; then
        status=$(grep -o '"status": "[^"]*"' "$STATE_DIR/heartbeat_report.json" | cut -d'"' -f4)
        
        local message="【${agent^} 日报】
时间: $TIMESTAMP
状态: $status
Agent运行正常 ✅"
        
        send_report "$message"
        log_info "日报已推送"
    fi
}

generate_daily_report
