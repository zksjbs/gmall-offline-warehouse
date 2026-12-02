# Flume 配置与拦截器

## 配置文件

| 文件 | 链路 | 启停脚本 |
|------|------|----------|
| `file_to_kafka.conf` | 日志文件 → Kafka `topic_log` | `f1.sh` |
| `kafka_to_hdfs_log.conf` | `topic_log` → HDFS 日志目录 | `f2.sh` |
| `kafka_to_hdfs_db.conf` | `topic_db` → HDFS 业务增量目录（按表分目录） | `f3.sh` |

## 渲染模板

conf 中的 `${KAFKA_BOOTSTRAP}` / `${TOPIC_LOG}` 等占位符来自 `scripts/utils/env.sh`，Flume 本身不解析环境变量，需先渲染：

```bash
scripts/utils/render_conf.sh flume/kafka_to_hdfs_log.conf > /opt/module/flume/job/kafka_to_hdfs_log.conf
```

## 编译拦截器

```bash
cd flume/interceptor
mvn clean package -DskipTests
cp target/gmall-flume-interceptor-1.0-SNAPSHOT-jar-with-dependencies.jar \
   $FLUME_HOME/lib/
```

需要 JDK 8 + Maven。3 个拦截器：

- `LogETLInterceptor`：采集端过滤非 JSON 脏日志。
- `TimestampInterceptor`：用日志 `ts` 覆盖 header `timestamp`，解决零点漂移。
- `TimestampAndTableNameInterceptor`：秒→毫秒时间戳 + 按 `table` 分目录。

> 相对原教程的改进：fastjson 升级到 1.2.83（修复已知漏洞）、解析失败统一丢弃并返回 null、
> 批量拦截使用迭代器安全删除、补充注释与常量。
