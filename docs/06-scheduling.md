# 06 调度、运维与数据质量

## 6.1 每日任务 DAG

```mermaid
flowchart TD
  START([T+1 触发]) --> SYNC[DataX 全量同步<br/>mysql_to_hdfs_full.sh all]
  START --> FLUME[Flume 持续消费<br/>topic_log / topic_db → HDFS]
  SYNC --> ODS[hdfs_to_ods.sh<br/>零拷贝挂载 ODS 分区]
  FLUME --> ODS
  ODS --> DIM[03-dim<br/>商品/优惠券/活动/地区/日期/用户拉链]
  DIM --> DWD[02-dwd<br/>10 张事实表]
  DWD --> DWS1[04-dws 1d<br/>当日汇总]
  DWS1 --> DWSN[04-dws nd<br/>近 7/30 日]
  DWS1 --> DWST[04-dws td<br/>历史至今]
  DWSN --> DWT[05-dwt<br/>可选主题累计层]
  DWST --> DWT
  DWSN --> ADS[06-ads<br/>16 张应用指标表]
  DWT --> ADS
  ADS --> DQ[quality/check.sh<br/>数据质量校验]
  DQ --> EXPORT[ADS 导出到 MySQL 报表库]
  EXPORT --> BI[Superset 刷新看板]
  DQ -->|失败| ALERT[告警并中断]
```

> **关键顺序**：DIM 必须先于 DWD（事实表要关联维度），DWD 先于 DWS，DWS 先于 ADS。
> [`scripts/hive/daily_load.sh`](../scripts/hive/daily_load.sh) 中的 `LAYERS` 数组即该顺序，勿随意调整。

## 6.2 任务清单

| 阶段 | 脚本 / SQL | 频率 | 幂等 |
|------|-----------|------|------|
| 集群启停 | `scripts/cluster/cluster.sh start\|stop` | 部署期 | — |
| 增量表初始化 | `scripts/sync/mysql_to_kafka_inc_init.sh all` | **仅首日** | 否（勿重复执行） |
| 全量同步 | `scripts/sync/mysql_to_hdfs_full.sh all <dt>` | 每日 | 是（写前清理目标路径） |
| ODS 挂载 | `scripts/hive/hdfs_to_ods.sh <dt>` | 每日 | 是 |
| 建库与参数 | `sql/00-init/01-create-database.sql` | 每日（IF NOT EXISTS） | 是 |
| 分层建模 | `sql/03-dim` → `02-dwd` → `04-dws` → `05-dwt` → `06-ads` | 每日 | 是（INSERT OVERWRITE） |
| 质量校验 | `scripts/quality/check.sh <dt>` | 每日 | 是 |
| 报表导出 | DataX（ADS → MySQL） | 每日 | 是 |

## 6.3 调度器配置要点

原教程使用 Azkaban / DolphinScheduler。接入时建议：

- **一个工作流，节点即脚本**：每个节点调用 `run_sql.sh <层> <文件> <do_date>`，失败自动重试 `MAX_RETRY` 次。
- **日期参数**：调度器内置 `${bizdate}` 传给 `do_date`，不要在 SQL 里写死日期。
- **依赖**：严格按 6.1 的 DAG 设置节点依赖；同层内按文件名排序串行执行。
- **补数**：调度器传历史日期即可，`daily_load.sh <历史日期>` 会重算该日全部下游分区。
- **告警**：`check.sh` 返回非 0 时触发告警并阻断后续导出节点。

DolphinScheduler 单机/集群部署与工作流实操可参考原教程第 13 章；本仓库不绑定具体调度产品，只要求脚本可被调用。

## 6.4 集群启停

```bash
scripts/cluster/cluster.sh start   # zk → hdp → kf → f1 → f2 → f3 → mxw
scripts/cluster/cluster.sh stop    # 逆序停止，并等待 Kafka 进程全部退出
```

也可单独操作：`zk.sh` / `hdp.sh` / `kf.sh` / `f1.sh` / `f2.sh` / `f3.sh` / `mxw.sh`，或 `xcall.sh <命令>` 在所有节点执行。

## 6.5 重跑与补数

| 场景 | 操作 |
|------|------|
| 某天 ADS 结果不对 | `scripts/hive/daily_load.sh <dt> 06-ads`（只重跑 ADS） |
| 某层逻辑变更 | `scripts/hive/daily_load.sh <dt> 04-dws` 后依次重跑下游层 |
| 全链路重算 | `scripts/hive/daily_load.sh <dt>` |
| 单表重跑 | `scripts/hive/run_sql.sh 02-dwd dwd_trade_order_detail_inc.sql <dt>` |
| ODS 原始数据重新同步 | 先 `mysql_to_hdfs_full.sh all <dt>`，再 `hdfs_to_ods.sh <dt> --refresh` |

所有 SQL 均为 `CREATE TABLE IF NOT EXISTS` + `INSERT OVERWRITE ... PARTITION(dt='${do_date}')`，同一天重复执行结果一致。

## 6.6 数据质量校验

[`sql/99-quality/quality_checks.sql`](../sql/99-quality/quality_checks.sql) 定义 7 组校验，由 `check.sh` 执行：

| ID | 校验项 | 通过条件 |
|----|--------|----------|
| Q1 | 关键分区行数 | ODS/DWD/ADS 行数 > 0 |
| Q2 | 事实表业务键唯一 | 重复数 = 0 |
| Q3 | 金额勾稽 | 原始金额 − 活动减免 − 优惠券减免 − 实付 = 0 |
| Q4 | 维度关联完整率 | 未匹配 SKU 数 = 0 |
| Q5 | 分区连续性 | 近 7 日分区数 = 7 |
| Q6 | 关键字段空值 | 空值记录数 = 0 |
| Q7 | 指标合理性 | 负数指标数 = 0 |

`DQ_FAIL_FAST=1`（默认）时任一校验失败立即中断并打印结果文件；设为 0 则只告警不中断。

## 6.7 监控与告警建议

- 采集侧：`topic_log` / `topic_db` 消费 lag、Flume channel 填充率、HDFS 当日目录是否生成。
- 计算侧：每个 Hive 任务耗时与失败次数、当天各层分区行数环比（波动 > 30% 告警）。
- 应用侧：ADS 表产出时间、报表刷新时间、看板空数据告警。
- 所有日志统一带时间戳（`log()` 函数），便于接入 ELK / Loki。

## 6.8 小文件治理

1. Flume 侧：`rollInterval=3600`、`rollSize=128MB`、`rollCount=0`、`gzip` 压缩（见 `flume/*.conf`）。
2. Hive 侧：`00-init` 中开启 `hive.merge.mapfiles` / `mapredfiles`，`merge.size.per.task=256MB`。
3. `MERGE_SMALL_FILES=1` 时 `daily_load.sh` 在跑批结束后输出合并提示；可对当天 ORC 分区执行 `INSERT OVERWRITE ... SELECT *` 触发重写合并。
4. 定期巡检：`hdfs fsck /user/hive/warehouse/gmall.db -files -blocks | grep "Total blocks"`。
