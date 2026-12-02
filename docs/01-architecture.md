# 01 架构与数据流

## 1.1 为什么需要两条采集通道

电商数据分两类，性质完全不同，因此走两条链路：

| 类型 | 特征 | 采集方式 | Kafka Topic | HDFS 落地路径 |
|------|------|----------|-------------|---------------|
| 用户行为日志 | 只追加、无更新、量大、半结构化 JSON | 前端埋点 → 日志文件 → Flume → Kafka → Flume → HDFS | `topic_log` | `/origin_data/gmall/log/topic_log/{yyyy-MM-dd}` |
| 业务数据 | 有 insert/update/delete、要求与业务库一致 | 全量表：DataX 查询同步；增量表：Maxwell 读 binlog | `topic_db` | `/origin_data/gmall/db/{表名}_full\|{表名}_inc/{yyyy-MM-dd}` |

```mermaid
flowchart LR
    subgraph 行为日志通道
      A1[埋点 SDK] --> A2[日志文件] --> A3[Flume 采集端] --> A4[(Kafka topic_log)] --> A5[Flume 消费端] --> A6[(HDFS /origin_data/gmall/log)]
    end
    subgraph 业务数据通道
      B1[(MySQL gmall)] -->|全量 17 表| B2[DataX] --> B6[(HDFS *_full)]
      B1 -->|增量 binlog 14 表| B3[Maxwell] --> B4[(Kafka topic_db)] --> B5[Flume 消费端] --> B7[(HDFS *_inc)]
    end
```

## 1.2 端到端流程

1. **产生数据**：埋点生成 JSON 日志；业务系统写入 MySQL `gmall`。
2. **采集**：
   - 日志：`file → Kafka`，Flume `TaildirSource` + `KafkaChannel`。
   - 业务增量：Maxwell 伪装成 MySQLslave 读 binlog，按主键分区写入 `topic_db`。
3. **落盘**：
   - `topic_log` 由 Flume `KafkaSource → FileChannel → HDFSSink` 按天写入。
   - `topic_db` 由另一组 Flume 按 header 中的 `tableName` 分表、按 `timestamp` 分天写入。
   - 全量表由 DataX 每日 `SELECT` 全量写入 `*_full/{do_date}`。
4. **入仓**：`hdfs_to_ods.sh` 用 `LOAD DATA INPATH` 把 HDFS 文件装载进 ODS 分区表。
5. **建模**：ODS → DWD（清洗/退化维度）→ DIM（维度，含拉链表）→ DWS（1d/nd 轻度汇总）→ DWT（累计主题）→ ADS（应用指标）。
6. **消费**：Superset 直连 ADS，或把 ADS 导出到 MySQL / OLAP 引擎供报表查询。

## 1.3 关键设计决策

### 零点漂移（数据漂移）

日志的**生成时间**与 Flume 写入 HDFS 的**处理时间**可能跨天。若用系统时间做分区，零点附近的日志会落错日期。

**解决**：自定义 Flume 拦截器 `TimestampInterceptor` 读取日志体里的 `ts` 字段，覆盖 event header 的 `timestamp`，HDFSSink 用 `%{timestamp}` 生成日期路径。业务数据通道的 `TimestampAndTableNameInterceptor` 同理，并把 Maxwell 的 `ts`（秒）转成毫秒、把 `table` 写入 header。

详见 [`flume/interceptor/`](../flume/interceptor/)。

### 小文件治理

HDFSSink 默认参数会滚动产生大量小文件，拖累 NameNode 内存与 Map 任务数。本项目统一配置：

```properties
a1.sinks.k1.hdfs.rollInterval = 3600
a1.sinks.k1.hdfs.rollSize    = 134217728   # 128 MB
a1.sinks.k1.hdfs.rollCount   = 0
a1.sinks.k1.hdfs.fileType    = CompressedStream
a1.sinks.k1.hdfs.codeC       = gzip
```

同时在 `daily_load.sh` 末尾对当天分区执行小文件合并（可选开关）。

### 同步策略选型

| 策略 | 工具 | 适用 | 优点 | 局限 |
|------|------|------|------|------|
| 全量同步 | DataX | 小表、维度表、低频变化表（17 张） | 逻辑简单、可重跑、无状态 | 大表重复存储 |
| 增量同步 | Maxwell + Flume | 大表、事务表（13 张） | 只传变更、可获取中间状态 | 首日需 bootstrap；需处理乱序与重复 |

> 增量表首日用 `maxwell-bootstrap` 做一次全量初始化，之后每日增量。详见 [04-data-sync.md](04-data-sync.md)。

### 分区与幂等

- 所有 Hive 表按 `dt string` 天分区。
- 所有装载使用 `INSERT OVERWRITE TABLE ... PARTITION (dt='${do_date}')`。
- 同步脚本写 HDFS 前先 `-test -e` 判断并清理目标路径，保证同一天重复执行结果一致。

## 1.4 组件版本清单

| 组件 | 版本 | 部署节点 | 备注 |
|------|------|----------|------|
| Hadoop | 3.3.x | 102/103/104 | HDFS + YARN |
| Hive | 3.1.3 | 102 | Metastore 存 MySQL `metastore` |
| MySQL | 8.0.31 | 102 | `gmall` 业务库 + `metastore` |
| ZooKeeper | 3.7.x | 102/103/104 | 奇数节点 |
| Kafka | 3.x | 102/103/104 | `topic_log` / `topic_db` |
| Flume | 1.10.1 | 102（采集）、104（消费） | 自定义拦截器 jar 放 `lib/` |
| Maxwell | 1.4x | 102 | 需 `mock_date` 参数定制版以对齐教学业务日期 |
| DataX | 3.0 | 102 | 作业 json 放 `job/import/` |
| JDK | 8 | 全部 | Flume 拦截器编译目标 |
| Azkaban / DolphinScheduler | — | 102 | 按日调度 |

## 1.5 集群与目录规划

| 节点 | 角色 |
|------|------|
| hadoop102 | NameNode / Hive Metastore / MySQL / Kafka / Maxwell / DataX / 采集 Flume / 调度器 |
| hadoop103 | DataNode / ResourceManager / Kafka / ZooKeeper |
| hadoop104 | DataNode / ZooKeeper / Kafka / 两组消费 Flume / Hive 客户端 |

HDFS 目录：

```
/origin_data/gmall/
├── log/topic_log/{dt}/                 # 用户行为日志（gzip）
└── db/
    ├── {table}_full/{dt}/             # 17 张全量表
    └── {table}_inc/{dt}/              # 13 张增量表

/user/hive/warehouse/gmall.db/         # Hive 表数据
```
