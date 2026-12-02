# 04 数据同步策略

## 4.1 两条通道

| 通道 | 数据源 | 工具链 | Kafka Topic | HDFS 落地 |
|------|--------|--------|-------------|-----------|
| 行为日志 | 前端埋点 JSON | Flume(Taildir→Kafka) → Flume(Kafka→HDFS) | `topic_log` | `${HDFS_ORIGIN_ROOT}/log/topic_log/{dt}` |
| 业务全量 | MySQL 小表/维度表 | DataX `SELECT` | — | `${HDFS_ORIGIN_ROOT}/db/{table}_full/{dt}` |
| 业务增量 | MySQL binlog 大表 | Maxwell → Kafka → Flume | `topic_db` | `${HDFS_ORIGIN_ROOT}/db/{table}_inc/{dt}` |

## 4.2 全量 vs 增量

| 对比项 | 全量同步 | 增量同步 |
|--------|----------|----------|
| 逻辑 | 每天把整表拉一份 | 只传新增与变更 |
| 优点 | 简单、无状态、易重跑 | 存储与传输开销小 |
| 缺点 | 大表重复存储 | 需与历史数据合并，首日要 bootstrap |
| 依赖 | 表无需特殊字段 | Maxwell 需 binlog（ROW 模式） |
| 中间状态 | 只能拿到当天最终状态 | 可获取一天内的所有变更 |
| 本项目选型 | DataX，17 张表 | Maxwell + Flume，13 张表 |

选型原则：**数据量小、变化少的用全量；数据量大、事务型的用增量**。

## 4.3 17 张全量表（DataX）

```
activity_info        activity_rule       base_category1     base_category2
base_category3       base_dic            base_province      base_region
base_trademark       cart_info           coupon_info        sku_attr_value
sku_info             sku_sale_attr_value spu_info           promotion_pos
promotion_refer
```

对应 ODS 表 `ods_{table}_full`，由 [`scripts/sync/mysql_to_hdfs_full.sh`](../scripts/sync/mysql_to_hdfs_full.sh) 驱动，支持单表或 `all`：

```bash
scripts/sync/mysql_to_hdfs_full.sh all 2022-06-08
scripts/sync/mysql_to_hdfs_full.sh sku_info 2022-06-08
```

### DataX 作业参数化

原教程把 MySQL 主机、账号、密码硬编码在每个 json 里。本仓库改为占位符，由脚本运行时用 `datax.py -p"-Dk=v"` 注入：

| 占位符 | 值来源 |
|--------|--------|
| `${mysql_host}` `${mysql_port}` `${mysql_database}` | `env.sh` |
| `${mysql_username}` `${mysql_password}` | `env.local.sh`（本地） |
| `${hdfs_default_fs}` `${targetdir}` | `env.sh` + 脚本按日期生成 |

示例见 [`datax/job/gmall.activity_info.json`](../datax/job/gmall.activity_info.json)，其余 16 张按 [`datax/gen_config/README.md`](../datax/gen_config/README.md) 生成。

## 4.4 13 张增量表（Maxwell + Flume）

```
cart_info            comment_info        coupon_use         favor_info
order_detail         order_detail_activity                  order_detail_coupon
order_info           order_refund_info   order_status_log   payment_info
refund_payment       user_info
```

对应 ODS 表 `ods_{table}_inc`。Maxwell 把 binlog 变更写入 `topic_db`，Flume 消费端按 header 中的 `tableName` 分表、按 `timestamp` 分天落盘。

### 首日全量初始化

Maxwell 只捕获启动之后的变更，历史存量数据不会被采集。首次部署必须执行一次 bootstrap：

```bash
scripts/sync/mysql_to_kafka_inc_init.sh all
```

脚本调用 `maxwell-bootstrap` 逐表灌入 Kafka，之后由 `f3.sh` 落到 HDFS 的 `*_inc/{dt}` 目录。

## 4.5 零点漂移与拦截器

日志的**生成时间**与 Flume **处理时间**可能跨天，直接用系统时间做分区会把 23:59 的日志算到次日。

| 拦截器 | 作用 |
|--------|------|
| `TimestampInterceptor` | 读日志体 `ts` 覆盖 header `timestamp` |
| `TimestampAndTableNameInterceptor` | Maxwell `ts`（秒）→ 毫秒；`table` → header `tableName` |
| `LogETLInterceptor` | 采集端过滤非 JSON 脏日志 |

源码见 [`flume/interceptor/`](../flume/interceptor/)。配置见 [`flume/README.md`](../flume/README.md)。

## 4.6 首日流程 vs 每日流程

```mermaid
flowchart TD
  subgraph 首日（一次性）
    S1[启动集群 cluster.sh start] --> S2[bootstrap 13 张增量表]
    S2 --> S3[DataX 全量同步 all]
    S3 --> S4[hdfs_to_ods.sh]
    S4 --> S5[dim_user_zip 首日装载]
    S5 --> S6[daily_load.sh 全链路]
  end
  subgraph 每日（T+1）
    D1[DataX 全量同步] --> D2[hdfs_to_ods.sh]
    D2 --> D3[daily_load.sh DIM→DWD→DWS→DWT→ADS]
    D3 --> D4[quality/check.sh]
    D4 --> D5[ADS 导出到报表库]
  end
```

## 4.7 ODS 装载：零拷贝挂载（重要优化）

原教程使用 `LOAD DATA INPATH`，会把文件从 `/origin_data` **移动**到 Hive warehouse，导致：

- 同一天无法重跑（原始目录已空，必须重新同步）；
- 原始数据被搬走，不利于回溯与审计。

本仓库改为 [`sql/01-ods/04_hdfs_to_ods.sql`](../sql/01-ods/04_hdfs_to_ods.sql) 中的：

```sql
ALTER TABLE ods_xxx ADD IF NOT EXISTS PARTITION (dt='${do_date}')
  LOCATION '${origin_root}/db/xxx_full/${do_date}';
```

数据保留原位，分区只是"指向"原始目录，天然幂等。若某天重新同步了数据，执行：

```bash
scripts/hive/hdfs_to_ods.sh 2022-06-08 --refresh
```

## 4.8 HDFS 目录规范

```
${HDFS_ORIGIN_ROOT}/
├── log/topic_log/{dt}/                 # 用户行为日志（gzip CompressedStream）
└── db/
    ├── {table}_full/{dt}/             # 17 张全量表（DataX，\t 分隔 + gzip）
    └── {table}_inc/{dt}/              # 13 张增量表（Maxwell JSON）
```

所有路径中的 `{dt}` 恒等于 `${do_date}`，格式 `yyyy-MM-dd`。
