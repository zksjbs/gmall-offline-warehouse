# 03 分层与命名规范

统一的规范是数仓可维护的前提。本仓库所有 SQL 均遵循以下约定。

## 3.1 六层职责

| 层 | 输入 | 输出 | 是否对外 | 主要操作 |
|----|------|------|----------|----------|
| ODS | HDFS 原始文件 | 与源系统同构的分区表 | 否 | `LOAD DATA`、JSON 解析 |
| DWD | ODS | 清洗后的事务型事实表 | 否 | 去重、脱敏、维度退化、枚举标准化 |
| DIM | ODS 全量/增量 | 一致性维度表 | 否 | 拉链、缓慢变化维处理 |
| DWS | DWD + DIM | 按主题/粒度的轻度汇总 | 否 | `GROUP BY` 1日/N日 |
| DWT | DWS + 历史 DWT | 历史至今累计主题表 | 否 | 昨日累计 + 今日新增 |
| ADS | DWS / DWT / DWD | 面向报表的指标宽表 | **是** | 最终聚合、比率计算 |

## 3.2 表命名

```
{层}_{数据域}_{业务过程/主题}_{粒度}_{周期/后缀}
```

| 层 | 模板 | 示例 |
|----|------|------|
| ODS | `ods_{业务表名}_{full\|inc}` / `ods_log_inc` | `ods_order_info_inc` |
| DWD | `dwd_{数据域}_{业务过程}_inc` | `dwd_trade_order_detail_inc`、`dwd_traffic_page_view_inc` |
| DIM | `dim_{维度}_{full\|zip}` | `dim_sku_full`、`dim_user_zip` |
| DWS | `dws_{数据域}_{粒度}_{过程}_{1d\|nd\|td}` | `dws_trade_user_sku_order_1d` |
| DWT | `dwt_{主题}_topic` | `dwt_user_topic` |
| ADS | `ads_{报表/指标名}` | `ads_order_stats_by_tm` |

**数据域枚举**：`trade`（交易）、`traffic`（流量）、`user`（用户）、`interaction`（互动）、`marketing`（营销）、`tool`（工具）。

**周期后缀**：`1d` 当日、`nd` 最近 N 日、`td` 历史至今、`_inc` 增量分区、`_full` 全量快照、`_zip` 拉链。

## 3.3 字段命名

- 统一小写 + 下划线，禁止保留字；布尔用 `is_xxx`（`0/1`）。
- 金额统一 `decimal(16,2)`，字段名以 `_amount` 结尾；比率以 `_rate` 结尾并注明单位。
- 时间字段：业务发生时间 `create_time` / `operate_time`；分区字段固定 `dt string`（`yyyy-MM-dd`）。
- 主键/外键：`id` 与 `{实体}_id`；维度退化字段沿用源字段名。
- 度量字段加注释说明口径，例如 `order_amount_1d -- 当日下单金额（不含运费）`。

## 3.4 分区、存储与压缩

```sql
PARTITIONED BY (dt STRING COMMENT '业务日期 yyyy-MM-dd')
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');
```

| 层 | 存储格式 | 说明 |
|----|----------|------|
| ODS | `TEXTFILE` + 外部表 + gzip 原始文件 | 保持源貌，便于回溯 |
| DWD / DIM / DWS / DWT / ADS | `ORC` + Snappy | 列存、谓词下推、压缩比高 |

> 所有表用 `EXTERNAL` 外部表（ODS 必须外部表，DROP 不误删数据）。

## 3.5 SQL 编写规范

1. 每个文件头部必须有注释块：表名、口径、输入表、输出分区、作者、更新日期。
2. 统一使用 `INSERT OVERWRITE TABLE ... PARTITION (dt = '${do_date}')`，`do_date` 由 `run_sql.sh` 通过 `hivevar` 注入，**SQL 内不硬编码日期**。
3. 显式列出字段，禁止 `SELECT *`（ODS 解析原始 JSON 除外）。
4. 关联维度表时统一使用 `/*+ MAPJOIN(dim) */` 或小表左连接，避免数据倾斜。
5. 空值处理：金额用 `COALESCE(x, 0)`，比率分母为 0 时用 `NULLIF` 保护。
6. 每个 ADS 指标必须能在 [07-metrics-and-bi.md](07-metrics-and-bi.md) 中找到对应口径条目。
7. 复杂逻辑拆 CTE（`WITH ... AS`），禁止超过 3 层嵌套子查询。

## 3.6 日期与重跑约定

| 概念 | 含义 |
|------|------|
| `do_date` | 业务日期，默认 `date -d "-1 day" +%F` |
| 分区 `dt` | 恒等于 `do_date` |
| 首日 | 需先执行 `mysql_to_kafka_inc_init.sh all` 初始化增量表 |
| 补数 | `daily_load.sh <历史日期>`，脚本自动清理该日分区后重算 |
| 幂等 | 同一 `do_date` 无论执行多少次，结果一致 |

## 3.7 变更流程

1. 修改 SQL → 本地用 `run_sql.sh <层> <文件> <日期>` 验证。
2. 更新受影响层的 [05-data-dictionary.md](05-data-dictionary.md) 或 [07-metrics-and-bi.md](07-metrics-and-bi.md)。
3. 补充 `CHANGELOG.md`。
4. 提交 PR，CI 会自动检查 SQL 编码、关键字与文档链接。
