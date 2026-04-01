#!/bin/bash
#================================================================
# DataSmith 心跳健康检查脚本
# 执行频率: 每分钟
# 编号: DE01
#================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$SCRIPT_DIR/../config"
LOG_DIR="$SCRIPT_DIR/../logs"
STATE_DIR="$SCRIPT_DIR/../state"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

source "$CONFIG_DIR/push_config.sh"

[ ! -d "$LOG_DIR" ] && mkdir -p "$LOG_DIR"
[ ! -d "$STATE_DIR" ] && mkdir -p "$STATE_DIR"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/heartbeat.log"; }
log_error() { echo "[$TIMESTAMP] [ERROR] $1" >> "$LOG_DIR/heartbeat.log"; }

send_alert() {
    local level=$1; local title=$2; local content=$3
    log_info "发送告警 [$level]: $title"
    curl -s -X POST "$FEISHU_WEBHOOK" \
        -H "Content-Type: application/json" \
        -d '{"msg_type": "text", "content": {"text": "【'$level'】'$title'\n时间: '$TIMESTAMP'\n内容: '$content'"}}' \
        > /dev/null 2>&1 &
}

# 检查项 - 开发环境跳过实际连接检查
check_sources() { 
    log_info "检查数据源... [开发模式-跳过]"
    # 开发环境跳过tushare检查
}

check_database() {
    log_info "检查数据库... [开发模式-跳过]"
    # 开发环境跳过DuckDB检查
}

check_tasks() {
    log_info "检查任务队列..."
    # 确保队列文件存在
    touch "$STATE_DIR/task_queue.txt"
    queue_size=$(wc -l < "$STATE_DIR/task_queue.txt" 2>/dev/null || echo 0)
    if [ "$queue_size" -gt 100 ]; then
        send_alert "P2" "DataSmith 任务积压" "积压: $queue_size"
    fi
}

check_disk() {
    log_info "检查磁盘空间..."
    disk_usage=$(df -h /data 2>/dev/null | awk 'NR==2 {print $5}' | cut -d'%' -f1)
    if [ -n "$disk_usage" ] && [ "$disk_usage" -gt 85 ]; then
        send_alert "P0" "DataSmith 磁盘不足" "使用率: ${disk_usage}%"
    fi
}

main() {
    log_info "========== DataSmith 心跳检查开始 =========="
    check_sources
    check_database
    check_tasks
    check_disk
    
    echo "{\"timestamp\": \"$TIMESTAMP\", \"agent_id\": \"DE01\", \"agent_name\": \"DataSmith\", \"status\": \"healthy\"}" > "$STATE_DIR/heartbeat_report.json"
    log_info "心跳报告已生成: healthy"
    log_info "========== 心跳检查完成 =========="
}

main "$@"
