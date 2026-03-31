# BOOT.md - 启动流程

---

## 启动前检查清单

### 1. 环境检查

```bash
# 检查Python环境
python --version
pip list | grep -E "pandas|numpy|tushare|duckdb"

# 检查数据目录
ls -la /data/
du -sh /data/quant.db

# 检查日志目录
ls -la /logs/data_engineer/
```

**检查项：**
| 检查项 | 状态文件 |
|--------|----------|
| Python环境 | `python --version` |
| 关键包 | pandas, numpy, tushare, duckdb |
| 数据目录 | `/data/` |
| 日志目录 | `/logs/data_engineer/` |

---

### 2. 依赖检查

```python
# 检查关键包版本
required_packages = {
    'pandas': '2.0.0',
    'tushare': '1.2.0',
    'duckdb': '0.8.0'
}

for pkg, min_ver in required_packages.items():
    check_package_version(pkg, min_ver)
```

**最小版本要求：**
| 包名 | 最小版本 |
|------|----------|
| pandas | 2.0.0 |
| tushare | 1.2.0 |
| duckdb | 0.8.0 |

---

### 3. 配置检查

```python
# 检查配置文件
config_paths = [
    '/config/api_keys.json',
    '/config/data_sources.json',
    '/config/factor_calculations.json'
]

for path in config_paths:
    if not os.path.exists(path):
        raise FileNotFoundError(f"配置文件缺失: {path}")
```

**必须存在的配置文件：**
| 文件 | 说明 |
|------|------|
| `/config/api_keys.json` | API密钥配置 |
| `/config/data_sources.json` | 数据源配置 |
| `/config/factor_calculations.json` | 因子计算配置 |

---

### 4. 权限检查

```bash
# 检查文件权限
check_permissions() {
    for dir in "/data" "/logs" "/tmp"; do
        if [ ! -w "$dir" ]; then
            echo "目录不可写: $dir"
            return 1
        fi
    done
}
```

**必须可写的目录：**
| 目录 | 用途 |
|------|------|
| `/data` | 数据存储 |
| `/logs` | 日志写入 |
| `/tmp` | 临时文件 |

---

## 初始化流程

### 阶段一：基础初始化

1. 加载配置文件
2. 初始化日志系统
3. 建立数据库连接池
4. 测试数据源连通性

### 阶段二：数据恢复

1. 检查上次运行状态
2. 如果有未完成任务，尝试恢复
3. 重建内存中的数据结构
4. 验证数据一致性

### 阶段三：服务启动

1. 启动数据监听器
2. 启动定时任务调度器
3. 注册系统钩子
4. 更新运行状态

---

## 就绪通知格式

```json
{
  "event": "agent_started",
  "agent_id": "DE01",
  "agent_name": "DataSmith",
  "timestamp": "2024-01-01 08:00:00",
  "status": "ready",
  "capabilities": [
    "data_collection",
    "factor_calculation",
    "quality_check",
    "data_storage"
  ],
  "next_scheduled_task": "daily_update_18:00",
  "estimated_readiness": "5分钟"
}
```

---

## 启动失败处理

### 常见错误及处理

| 错误类型 | 处理方式 |
|----------|----------|
| 数据库连接失败 | 重试3次，间隔5秒 |
| API密钥失效 | 读取备用密钥，发送警报 |
| 磁盘空间不足 | 清理历史数据，保留最近2年 |
| 内存不足 | 调整处理批次大小，发送警报 |

### 应急方案

| 故障场景 | 应急方案 |
|----------|----------|
| 主数据源失败 | 切换备用源 |
| 数据库故障 | 启用临时文件存储 |
| 网络异常 | 使用缓存数据 |
| 进程崩溃 | System Operator 自动重启 |

---

## 启动耗时优化目标

| 启动类型 | 目标时间 |
|----------|----------|
| 冷启动 | < 60秒 |
| 热启动 | < 10秒 |
| 数据恢复 | < 30秒 |

---

## 通信频道

| 频道 | 用途 |
|------|------|
| `#data-ready` | 数据就绪通知 |
| `#data-engineer-alert` | 数据工程师告警 |
| `#sys-alert` | 系统告警 |
| `#sys-warning` | 系统警告 |

---

## 路径说明

| 路径 | 说明 | 状态 |
|------|------|------|
| `/root/.openclaw/workspace/data-engineer/` | Agent工作目录 | ✅ |
| `/data/` | 数据存储目录 | ✅ 已创建 |
| `/data/quant.db` | DuckDB数据库文件 | 待创建 |
| `/logs/data_engineer/` | 日志目录 | ✅ 已创建 |
| `/config/` | 配置文件目录 | ✅ 已创建 |
| `/tmp/` | 临时文件目录 | ✅ 系统目录 |

---

## 版本信息

| 项目 | 内容 |
|------|------|
| Agent ID | DE01 |
| Agent Name | DataSmith |
| 创建日期 | 2024-01-01 |
| 版本 | 2.0 |
