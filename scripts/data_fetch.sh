#!/bin/bash
#================================================================
# DataSmith 股票数据获取脚本 v3.0
# 数据源: baostock（稳定）
# 功能：获取股票数据 + 技术指标分析
#================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$SCRIPT_DIR/../data"
REPORT_DIR="$SCRIPT_DIR/../reports"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

source "$SCRIPT_DIR/../config/push_config.sh"

[ ! -d "$DATA_DIR" ] && mkdir -p "$DATA_DIR"
[ ! -d "$REPORT_DIR" ] && mkdir -p "$REPORT_DIR"
[ ! -d "$LOG_DIR" ] && mkdir -p "$LOG_DIR"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/data_fetch.log"; }
log_error() { echo "[$TIMESTAMP] [ERROR] $1" >> "$LOG_DIR/data_fetch.log"; }

#================================================================
# 获取股票数据
#================================================================
fetch_stock() {
    local market=$1  # sh 或 sz
    local symbol=$2
    local name=$3
    
    python3 << EOF
import baostock as bs
import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import json

market = "$market"
symbol = "$symbol"
name = "$name"
date_today = datetime.now().strftime('%Y-%m-%d')
start_date = (datetime.now() - timedelta(days=60)).strftime('%Y-%m-%d')

try:
    # 登录
    lg = bs.login()
    if lg.error_code != '0':
        raise Exception(f"登录失败: {lg.error_msg}")
    
    # 获取日线数据
    rs = bs.query_history_k_data_plus(
        f"{market}.{symbol}",
        "date,code,open,high,low,close,volume,amount,turn,pctChg",
        start_date=start_date,
        end_date=date_today,
        frequency="d"
    )
    
    if rs.error_code != '0':
        raise Exception(f"查询失败: {rs.error_msg}")
    
    data_list = []
    while rs.next():
        data_list.append(rs.get_row_data())
    
    if not data_list:
        raise Exception("无数据")
    
    df = pd.DataFrame(data_list, columns=rs.fields)
    df['close'] = pd.to_numeric(df['close'])
    df['pctChg'] = pd.to_numeric(df['pctChg'])
    df['open'] = pd.to_numeric(df['open'])
    df['high'] = pd.to_numeric(df['high'])
    df['low'] = pd.to_numeric(df['low'])
    df['volume'] = pd.to_numeric(df['volume'])
    
    # ===== 技术指标 =====
    
    # MA均线
    df['MA5'] = df['close'].rolling(5).mean()
    df['MA10'] = df['close'].rolling(10).mean()
    df['MA20'] = df['close'].rolling(20).mean()
    
    # MACD
    exp12 = df['close'].ewm(span=12, adjust=False).mean()
    exp26 = df['close'].ewm(span=26, adjust=False).mean()
    df['MACD'] = exp12 - exp26
    df['Signal'] = df['MACD'].ewm(span=9, adjust=False).mean()
    
    # RSI
    delta = df['close'].diff()
    gain = delta.where(delta > 0, 0).rolling(14).mean()
    loss = (-delta.where(delta < 0, 0)).rolling(14).mean()
    rs_val = gain / loss
    df['RSI'] = 100 - (100 / (1 + rs_val))
    
    bs.logout()
    
    latest = df.iloc[-1]
    
    # 信号判断
    signals = []
    if latest['MACD'] > latest['Signal']:
        signals.append("MACD✅")
    else:
        signals.append("MACD⚠️")
    
    rsi = latest['RSI']
    if rsi < 30:
        signals.append("RSI超卖")
    elif rsi > 70:
        signals.append("RSI超买")
    else:
        signals.append("RSI正常")
    
    if latest['close'] > latest['MA20']:
        signals.append("站上20日线")
    else:
        signals.append("跌破20日线")
    
    # 保存CSV
    csv_file = f"$DATA_DIR/{symbol}_{datetime.now().strftime('%Y%m%d')}.csv"
    df.to_csv(csv_file, index=False, encoding='utf-8-sig')
    
    result = {
        "name": name,
        "symbol": f"{market}.{symbol}",
        "close": round(float(latest['close']), 2),
        "change": round(float(latest['pctChg']), 2),
        "rsi": round(float(rsi), 1),
        "signals": " ".join(signals),
        "count": len(df),
        "status": "success"
    }
    print(json.dumps(result, ensure_ascii=False))
    
except Exception as e:
    result = {"name": name, "symbol": symbol, "status": "error", "msg": str(e)[:50]}
    print(json.dumps(result, ensure_ascii=False))
EOF
}

#================================================================
# 股票列表
#================================================================
STOCKS=(
    "sh:600519:贵州茅台"
    "sz:000001:平安银行"
    "sz:000002:万科A"
    "sz:000333:美的集团"
    "sz:000858:五粮液"
    "sz:600036:招商银行"
    "sz:600276:恒瑞医药"
    "sh:600887:伊利股份"
    "sh:601012:隆基绿能"
    "sh:601318:中国人寿"
    "sh:601398:工商银行"
    "sh:601857:中国石油"
    "sh:601888:中国中免"
    "sh:603259:药明康德"
    "sh:603288:海天味业"
    "sz:000651:格力电器"
    "sz:000876:新希望"
    "sz:002594:比亚迪"
    "sz:300750:宁德时代"
    "sh:688041:寒武纪"
)

#================================================================
# 主流程
#================================================================
main() {
    log_info "========== DataSmith v3.0 数据获取开始 =========="
    
    success=0
    fail=0
    results=""
    
    for stock in "${STOCKS[@]}"; do
        IFS=':' read -r market symbol name <<< "$stock"
        log_info "获取 $name ($market.$symbol)..."
        
        result=$(fetch_stock "$market" "$symbol" "$name")
        
        if echo "$result" | grep -q '"status": "success"'; then
            results+="$result"$'\n'
            ((success++))
            log_info "$name 获取成功"
        else
            ((fail++))
            log_error "$name 获取失败"
        fi
    done
    
    # 生成报告
    log_info "生成报告..."
    
    message="【DataSmith 股票日报】
$TIMESTAMP
═══════════════════════════════"

    echo "$results" | while read -r line; do
        [ -z "$line" ] && continue
        
        data=$(echo "$line" | python3 -c "
import sys,json
d=json.load(sys.stdin)
print(f\"{d['name']}|{d['symbol']}|{d['close']}|{d['change']}|{d['rsi']}|{d['signals']}\")
" 2>/dev/null)
        [ -z "$data" ] && continue
        
        IFS='|' read -r nam sym close change rsi signals <<< "$data"
        
        emoji="📈"
        if (( $(echo "$change < 0" | bc -l 2>/dev/null || echo 0) )); then
            emoji="📉"
        fi
        
        message+="\n\n$emoji $nam"
        message+="\n   $sym | 收盘: $close | ${change}%"
        message+="\n   RSI: $rsi | $signals"
    done

    message+="\n═══════════════════════════════"
    message+="\n✅ $success只成功 | ❌ $fail只失败"
    message+="\n数据来源: baostock"
    
    # 推送
    curl -s -X POST "$FEISHU_WEBHOOK" \
        -H "Content-Type: application/json" \
        -d "{\"msg_type\": \"text\", \"content\": {\"text\": \"$message\"}}" \
        > /dev/null 2>&1 &
    
    log_info "报告已推送"
    echo "完成: $success 成功, $fail 失败"
}

main "$@"
