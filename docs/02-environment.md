# 02 环境准备与部署

## 2.1 前置条件

| 项 | 要求 |
|----|------|
| 操作系统 | Linux（CentOS 7 / Ubuntu 20.04+），3 节点 |
| JDK | 1.8（Flume 拦截器、Maxwell、Hadoop 均依赖） |
| 内存 | 每节点 ≥ 8 GB（3 节点伪分布式可适当降低） |
| 免密 | 管理节点可 `ssh` 到所有节点；`~/bin` 已加入 PATH |
| 组件 | 见 [01-architecture.md](01-architecture.md) 版本清单 |
| 业务库 | MySQL 中已创建 `gmall` 并灌入模拟数据 |

## 2.2 部署顺序（有依赖，勿颠倒）

```mermaid
flowchart LR
  A[MySQL 业务库 + Metastore 库] --> B[Hadoop HDFS/YARN]
  B --> C[Hive 3.1.3]
  C --> D[ZooKeeper]
  D --> E[Kafka]
  E --> F[Flume 采集/消费]
  F --> G[Maxwell]
  G --> H[DataX]
  H --> I[调度器]
  I --> J[Superset]
```

1. **MySQL**：建 `gmall`（utf8mb4）与 `metastore` 两个库。
2. **Hadoop**：HDFS + YARN，确认 `hadoop fs -ls /` 可用。
3. **Hive**：解压 3.1.3，处理 `log4j-slf4j-impl` 冲突，拷贝 MySQL JDBC 驱动，渲染 [`deploy/hive-site.xml`](../deploy/hive-site.xml)，初始化 Metastore。
4. **ZooKeeper / Kafka**：3 节点集群，创建 `topic_log` 与 `topic_db`。
5. **Flume**：渲染 3 个 conf，编译并部署拦截器 jar。
6. **Maxwell**：渲染 [`maxwell/config.properties`](../maxwell/config.properties)，确保 MySQL 已开启 binlog（ROW 模式）。
7. **DataX**：生成 17 张全量表的 job json 到 `$DATAX_HOME/job/import/`。
8. **调度器 / BI**：可选，见 [06-scheduling.md](06-scheduling.md)、[07-metrics-and-bi.md](07-metrics-and-bi.md)。

## 2.3 配置模板统一渲染

仓库内所有配置都是带 `${VAR}` 占位符的**模板**，真实值只在 `scripts/utils/env.local.sh` 中维护（已被 `.gitignore` 排除）：

```bash
cp scripts/utils/env.sh scripts/utils/env.local.sh
vi scripts/utils/env.local.sh          # 填主机、路径、账号

scripts/utils/render_conf.sh deploy/hive-site.xml          > $HIVE_HOME/conf/hive-site.xml
scripts/utils/render_conf.sh maxwell/config.properties     > $MAXWELL_HOME/config.properties
scripts/utils/render_conf.sh flume/file_to_kafka.conf      > $FLUME_HOME/job/file_to_kafka.conf
scripts/utils/render_conf.sh flume/kafka_to_hdfs_log.conf  > $FLUME_HOME/job/kafka_to_hdfs_log.conf
scripts/utils/render_conf.sh flume/kafka_to_hdfs_db.conf   > $FLUME_HOME/job/kafka_to_hdfs_db.conf
```

> 渲染需要 `envsubst`（`gettext` 包）。渲染产物含真实口令，只落在本机，禁止提交 Git。

## 2.4 Hive 关键配置

```sql
-- Metastore 初始化
CREATE DATABASE metastore DEFAULT CHARACTER SET utf8;
schematool -initSchema -dbType mysql -verbose;

-- 中文注释支持（否则建表注释乱码，见 FAQ Q3）
USE metastore;
ALTER TABLE COLUMNS_V2  MODIFY COLUMN COMMENT varchar(256) CHARACTER SET utf8;
ALTER TABLE TABLE_PARAMS MODIFY COLUMN PARAM_VALUE mediumtext CHARACTER SET utf8;
```

`hive-site.xml` 中已开启 `hive.exec.dynamic.partition.mode=nonstrict`，因为大量 DWD/DWS SQL 使用动态分区写法。

## 2.5 Kafka Topic

```bash
$KAFKA_HOME/bin/kafka-topics.sh --bootstrap-server $KAFKA_BOOTSTRAP \
  --create --topic topic_log --partitions 3 --replication-factor 2
$KAFKA_HOME/bin/kafka-topics.sh --bootstrap-server $KAFKA_BOOTSTRAP \
  --create --topic topic_db  --partitions 3 --replication-factor 2
```

## 2.6 Flume 拦截器编译

```bash
cd flume/interceptor
mvn clean package -DskipTests
cp target/gmall-flume-interceptor-1.0-SNAPSHOT-jar-with-dependencies.jar $FLUME_HOME/lib/
```

详见 [flume/README.md](../flume/README.md)。

## 2.7 验证清单

| # | 检查 | 期望 |
|---|------|------|
| 1 | `hadoop fs -ls /` | 正常返回 |
| 2 | `hive -e "show databases;"` | 有 `gmall` |
| 3 | `kafka-topics.sh --list` | 有 `topic_log` / `topic_db` |
| 4 | `jps`（各节点） | QuorumPeerMain / Kafka / NameNode 等齐全 |
| 5 | 生成模拟数据后 `kafka-console-consumer.sh --topic topic_log` | 能看到 JSON 日志 |
| 6 | `hadoop fs -ls /origin_data/gmall/log/topic_log/` | 出现当天目录 |
| 7 | `scripts/hive/run_sql.sh 00-init 01-create-database.sql <日期>` | 无报错 |
| 8 | `scripts/quality/check.sh <日期>` | 校验通过 |

完成以上 8 项后，即可按 [README 快速开始](../README.md#七快速开始) 执行首次跑批。
