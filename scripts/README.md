# 脚本说明

所有脚本统一 `source scripts/utils/env.sh`，不硬编码主机名、路径与口令。

| 目录 | 脚本 | 作用 |
|------|------|------|
| `utils/` | `env.sh` | 全局配置 + 公共函数（日志、日期解析、HDFS 幂等、Hive 执行器） |
| `cluster/` | `cluster.sh` | 一键启停整条采集链路 |
| `cluster/` | `zk.sh` `hdp.sh` `kf.sh` `f1.sh` `f2.sh` `f3.sh` `mxw.sh` | 各组件启停 |
| `sync/` | `mysql_to_hdfs_full.sh` | DataX 全量表同步（17 张，支持 `all`） |
| `sync/` | `mysql_to_kafka_inc_init.sh` | Maxwell bootstrap，增量表首日全量初始化（13 张） |
| `hive/` | `run_sql.sh` | 执行单个 SQL 文件：`<层目录> <文件名> <do_date>` |
| `hive/` | `hdfs_to_ods.sh` | HDFS 原始文件 → ODS 分区 |
| `hive/` | `daily_load.sh` | 按日全链路编排（ODS→ADS） |
| `quality/` | `check.sh` | 数据质量校验入口 |

## 统一约定

```bash
# 业务日期：不传则取 T-1
scripts/hive/daily_load.sh 2022-06-08

# 单文件重跑
scripts/hive/run_sql.sh 06-ads ads_trade.sql 2022-06-08

# 只跑某一层
scripts/hive/daily_load.sh 2022-06-08 04-dws
```

所有脚本遵循：可重复执行、失败立即退出（`set -euo pipefail`）、日志带时间戳、不修改仓库内文件。
