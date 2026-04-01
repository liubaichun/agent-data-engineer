#!/bin/bash
#================================================================
# DataSmith 心跳健康检查脚本
# 执行频率: 每分钟
# 编号: DE01
#================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$SCRIPT_DIR/../logs"
STATE_DIR="$SCRIPT_DIR/../state"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

[ ! -d "$LOG_DIR" ] && mkdir -p "$LOG_DIR"
[ ! -d "$STATE_DIR" ] && mkdir -p "$STATE_DIR"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/heartbeat.log"; }
log_error() { echo "[$TIMESTAMP] [ERROR] $1" >> "$LOG_DIR/heartbeat.log"; }

#================================================================
# 发送告警（通过OpenClaw）
#================================================================
send_alert() {
    local level=$1
    local title=$2
    local content=$3
    
    log_info "发送告警 [$level]: $title - $content"
    
    local message="【DataSmith $level】$title
时间: $TIMESTAMP
内容: $content"
    
    timeout 10 openclaw agent --agent data-engineer --message "$message" --deliver --reply-channel wecom > /dev/null 2>&1 &
}

#================================================================
# 1. 数据源连接检查
#================================================================
check_data_sources() {
    log_info "检查数据源连接..."
    
    sources_status="healthy"
    
    # 检查tushare连接（示例）
    if ! timeout 5 python3 -c "import tushare" 2>/dev/null; then
        sources_status="warning"
        log_error "数据源连接异常"
        send_alert "P2" "数据源连接异常" "tushare模块可能有问题"
    fi
    
    echo "$sources_status"
}

#================================================================
# 2. 数据库连接检查
#================================================================
check_database() {
    log_info "检查数据库连接..."
    
    db_status="healthy"
    
    # 检查duckdb/sqlite连接
    if ! timeout 5 python3 -c "import duckdb; duckdb.connect()" 2>/dev/null; then
        db_status="warning"
        log_error "数据库连接异常"
        send_alert "P2" "数据库连接异常" "DuckDB连接失败"
    fi
    
    echo "$db_status"
}

#================================================================
# 3. 数据处理任务检查
#================================================================
check_tasks() {
    log_info "检查数据处理任务..."
    
    tasks_status="healthy"
    
    # 检查任务队列
    if [ -f "$STATE_DIR/task_queue.txt" ]; then
        queue_size=$(wc -l < "$STATE_DIR/task_queue.txt" 2>/dev/null || echo 0)
        if [ "$queue_size" -gt 100 ]; then
            tasks_status="warning"
            log_error "任务队列积压: $queue_size"
            send_alert "P2" "任务队列积压" "当前积压: $queue_size"
        fi
    fi
    
    echo "$tasks_status"
}

#================================================================
# 4. 磁盘空间检查（数据目录）
#================================================================
check_disk() {
    log_info "检查磁盘空间..."
    
    disk_status="healthy"
    
    disk_usage=$(df -h /data 2>/dev/null | awk 'NR==2 {print $5}' | cut -d'%' -f1)
    if [ -n "$disk_usage" ] && [ "$disk_usage" -gt 85 ]; then
        disk_status="error"
        log_error "数据目录空间不足: ${disk_usage}%"
        send_alert "P0" "磁盘空间不足" "数据目录使用率: ${disk_usage}%"
    fi
    
    echo "$disk_status"
}

#================================================================
# 生成心跳报告
#================================================================
generate_report() {
    local sources_status=$1
    local db_status=$2
    local tasks_status=$3
    local disk_status=$4
    
    local overall_status="healthy"
    if [[ "$db_status" == "error" ]] || [[ "$disk_status" == "error" ]]; then
        overall_status="critical"
    elif [[ "$sources_status" == "warning" ]] || [[ "$tasks_status" == "warning" ]]; then
        overall_status="warning"
    fi
    
    cat > "$STATE_DIR/heartbeat_report.json" << EOF
{
  "timestamp": "$TIMESTAMP",
  "agent_id": "DE01",
  "agent_name": "DataSmith",
  "status": "$overall_status",
  "sources_status": "$sources_status",
  "database_status": "$db_status",
  "tasks_status": "$tasks_status",
  "disk_status": "$disk_status"
}
EOF
    
    log_info "心跳报告已生成: $overall_status"
}

#================================================================
# 主流程
#================================================================
main() {
    log_info "========== DataSmith 心跳检查开始 =========="
    
    sources_status=$(check_data_sources)
    db_status=$(check_database)
    tasks_status=$(check_tasks)
    disk_status=$(check_disk)
    
    generate_report "$sources_status" "$db_status" "$tasks_status" "$disk_status"
    
    log_info "========== DataSmith 心跳检查完成 =========="
}

main "$@"
