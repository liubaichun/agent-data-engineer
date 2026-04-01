#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$SCRIPT_DIR/../config"
STATE_DIR="$SCRIPT_DIR/../state"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

source "$CONFIG_DIR/push_config.sh"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/status.log"; }

send_report() {
    curl -s -X POST "$FEISHU_WEBHOOK"         -H "Content-Type: application/json"         -d '{"msg_type": "text", "content": {"text": "【${agent_name} 日报】\n时间: $TIMESTAMP\n状态: 运行正常 ✅"}}'         > /dev/null 2>&1 &
}

if [ -f "$STATE_DIR/heartbeat_report.json" ]; then
    agent_name=$(grep -o '"agent_name": "[^"]*"' "$STATE_DIR/heartbeat_report.json" | cut -d'"' -f4)
    status=$(grep -o '"status": "[^"]*"' "$STATE_DIR/heartbeat_report.json" | cut -d'"' -f4)
    
    message="【${agent_name} 日报】
时间: $TIMESTAMP
状态: ${status}"
    
    curl -s -X POST "$FEISHU_WEBHOOK"         -H "Content-Type: application/json"         -d "{\"msg_type\": \"text\", \"content\": {\"text\": \"$message\"}}"         > /dev/null 2>&1 &
    
    log_info "日报已推送"
fi
