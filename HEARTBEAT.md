# HEARTBEAT.md - 心跳配置

---

## 心跳任务定义

| 项目 | 内容 |
|------|------|
| 任务名称 | 数据流水线健康检查 |
| 执行频率 | 每30分钟一次 |
| 检查时间 | 每天 00:00 - 23:59 |
| 超时时间 | 5分钟 |

---

## 健康检查项（共5项）

### 1. 进程状态检查

```bash
ps aux | grep "data_pipeline" | grep -v grep
```

**阈值：**
| 指标 | 阈值 | 处理方式 |
|------|------|----------|
| 进程存活 | ≥1个 | 自动重启 |
| CPU使用率 | < 80% | 记录日志 |
| 内存使用 | < 2GB | 记录日志 |

---

### 2. 数据时效性检查

```python
# 检查最新数据日期
latest_date = get_latest_data_date()
current_date = datetime.now().date()

if (current_date - latest_date).days > 1:
    raise Exception("数据更新滞后超过1天")
```

**阈值：**
| 指标 | 阈值 | 报警级别 |
|------|------|----------|
| 数据延迟 | > 1天 | 立即告警 |
| 缺失值比例 | < 0.1% | P2告警 |

---

### 3. 存储空间检查

```bash
df -h /data | awk 'NR==2 {if ($5 > 90) exit 1}'
```

**阈值：**
| 指标 | 阈值 | 处理方式 |
|------|------|----------|
| 磁盘使用率 | < 90% | 正常 |
| 磁盘使用率 | ≥90% | 告警 + 清理 |

---

### 4. 数据库连接检查

```python
# 测试数据库连接
conn = duckdb.connect('/data/quant.db')
result = conn.execute("SELECT 1").fetchone()
conn.close()
```

**路径：** `/data/quant.db`（DuckDB数据库）

---

### 5. 网络连通性检查

```bash
curl -s --connect-timeout 5 https://api.tushare.pro | grep -q "200"
```

**检查项：**
| 数据源 | 阈值 |
|--------|------|
| tushare_pro API | 响应时间 < 3s |
| baostock | 数据完整率 > 99% |

---

## 心跳报告格式

```json
{
  "timestamp": "2024-01-01 12:00:00",
  "agent_id": "DE01",
  "agent_name": "DataSmith",
  "status": "healthy",
  "metrics": {
    "last_data_update": "2024-01-01 18:30:00",
    "data_freshness_hours": 1.5,
    "disk_usage_percent": 45,
    "process_memory_mb": 512,
    "database_size_gb": 2.3
  },
  "checks": {
    "process": "pass",
    "data_freshness": "pass",
    "disk_space": "pass",
    "database": "pass",
    "network": "pass"
  }
}
```

---

## 异常处理流程

| 级别 | 条件 | 处理方式 |
|------|------|----------|
| **轻度异常** | 单个检查失败 | 记录日志，自动重试 |
| **中度异常** | 连续2次失败 | 发送警告到 `#sys-warning` |
| **严重异常** | 连续3次失败 | 发送告警到 `#sys-alert`，通知System Operator |
| **致命异常** | 进程挂掉 | System Operator 自动重启 |

---

## 报警规则

| 级别 | 条件 | 通知方式 |
|------|------|----------|
| P0 | 数据完全不可用 | 立即推送 + 电话 |
| P1 | 延迟超过1小时 | 飞书通知 |
| P2 | 异常值超标 | 记录日志 |
| P3 | 轻微异常 | 周报汇总 |

---

## 通信频道

| 频道 | 用途 |
|------|------|
| `#data-ready` | 数据就绪通知 |
| `#sys-alert` | 系统告警 |
| `#sys-warning` | 系统警告 |

---

## 上次心跳

_尚未执行_

---

## 路径说明

| 路径 | 说明 |
|------|------|
| `/data/` | 数据存储目录 |
| `/data/quant.db` | DuckDB数据库文件 |
| `/logs/data_engineer/` | 日志目录 |
| `/config/` | 配置文件目录 |

**配置文件清单：**
- `/config/api_keys.json` - API密钥
- `/config/data_sources.json` - 数据源配置
- `/config/factor_calculations.json` - 因子计算配置
