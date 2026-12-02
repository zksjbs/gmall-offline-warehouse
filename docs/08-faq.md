# 08 常见问题（FAQ）

## Q1 零点附近的日志落到了错误的日期分区

**现象**：23:59 生成的日志出现在次日 `dt` 分区。

**原因**：HDFSSink 默认用 events 进入 Flume 的系统时间生成路径。

**解决**：启用 `TimestampInterceptor`（日志）/`TimestampAndTableNameInterceptor`（业务），用消息体里的 `ts` 覆盖 header `timestamp`。确认 `flume/lib/` 下已放编译好的拦截器 jar，且 conf 里 `interceptors` 配置生效。

---

## Q2 HDFS 上出现大量小文件

**现象**：单个分区下几千个几 KB 的 gzip 文件，NameNode 内存上涨，Hive 查询极慢。

**解决**：
- Flume 配置 `rollInterval=3600`、`rollSize=134217728`、`rollCount=0`、`fileType=CompressedStream`、`codeC=gzip`；
- `daily_load.sh` 末尾打开 `MERGE_SMALL_FILES=1` 合并 ORC 分区；
- Hive 端设置 `hive.merge.mapfiles=true`、`hive.merge.size.per.task=256000000`。

---

## Q3 Hive 建表中文注释乱码

**原因**：Metastore 默认 `latin1`。

**解决**：初始化 Metastore 后执行

```sql
USE metastore;
ALTER TABLE COLUMNS_V2 MODIFY COLUMN COMMENT varchar(256) CHARACTER SET utf8;
ALTER TABLE TABLE_PARAMS MODIFY COLUMN PARAM_VALUE mediumtext CHARACTER SET utf8;
```

并把 JDBC URL 加上 `useUnicode=true&characterEncoding=UTF-8`。

---

## Q4 DataX 同步报 "目标路径不存在"

**原因**：`hdfswriter` 要求目标目录提前存在。

**解决**：`mysql_to_hdfs_full.sh` 中的 `handle_targetdir()` 会先 `hadoop fs -test -e` 并 `mkdir -p`；直接调用 DataX 时需手工创建 `${targetdir}`。

---

## Q5 同一天重复跑批，数据翻倍

**原因**：用了 `INSERT INTO` 或 HDFS 目标路径未清理。

**解决**：本项目统一 `INSERT OVERWRITE ... PARTITION(dt='${do_date}')`，且同步脚本写前清理目标路径。若曾手工导入过数据，先执行：

```bash
hadoop fs -rm -r -f /origin_data/gmall/db/{table}_full/${do_date}
hive -e "ALTER TABLE gmall.ods_xxx DROP IF EXISTS PARTITION (dt='${do_date}')"
```

---

## Q6 增量表首日没有数据

**原因**：Maxwell 只捕获**启动之后**的 binlog 变更，历史存量数据不会被采集。

**解决**：首日执行一次 `scripts/sync/mysql_to_kafka_inc_init.sh all`，用 `maxwell-bootstrap` 把 13 张增量表全量灌入 Kafka。

---

## Q7 Maxwell 的 `ts` 与业务日期不一致

**原因**：教学环境用 `mock_date` 参数把 binlog 时间戳的日期部分改成模拟业务日期；生产环境不需要，两者天然一致。

**解决**：生产部署删除 `mock_date`；教学环境在 `maxwell/config.properties` 中设为对应的 `do_date`。

---

## Q8 JOIN 时数据倾斜、任务卡在 99%

**排查顺序**：
1. `SELECT key, count(*) ... GROUP BY key ORDER BY 2 DESC LIMIT 20` 找热点 key；
2. 空值/NULL key 单独过滤或加盐；
3. 维度表用 `MAPJOIN`；
4. 大表倾斜开启 `hive.groupby.skewindata=true` / `hive.optimize.skewjoin=true`；
5. Maxwell 侧已配置 `producer_partition_by=primary_key` 保证同主键进同分区，避免乱序。

---

## Q9 用户维度既要历史状态又要当前状态

用**拉链表** `dim_user_zip`：`start_date` / `end_date` 标记有效期，当日新增/变更与历史链合并。查询某天快照用 `WHERE '${do_date}' BETWEEN start_date AND end_date`；查询当前状态用 `end_date='9999-12-31'`。参见 `sql/03-dim/dim_user_zip.sql`。

---

## Q10 如何快速验证一次跑批是否正确

```bash
scripts/quality/check.sh 2022-06-08
```

校验分区非空、主键唯一、金额勾稽、维度关联完整率。若校验失败，`check.sh` 返回非 0 并打印失败项，可直接接入调度告警。

---

## Q11 想在一台机器上体验，一定要 3 节点集群吗

不需要完整集群也能**阅读与静态验证** SQL：CI 会做语法/编码检查。若想真正跑数，可用单节点伪分布式（Hadoop + Hive + MySQL + Kafka），把 `env.sh` 中所有主机指向同一台即可。完整 `docker-compose` 演示环境在 Roadmap 中。

---

## Q12 提交时误把密码写进配置了怎么办

立刻改密码并重写 Git 历史（`git filter-repo`），不要只删文件。本仓库已用 `.gitignore` 排除 `.env*`、`*token*.txt`、`*credential*`，且所有示例密码统一为 `CHANGE_ME`。
