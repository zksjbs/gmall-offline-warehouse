-- =============================================================================
-- 文件：sql/00-init/01-create-database.sql
-- 层级：初始化
-- 作用：创建 Hive 数据库，并设置本仓库 SQL 所需的运行参数
-- 执行：scripts/hive/run_sql.sh 00-init 01-create-database.sql <do_date>
-- 参数：${db} Hive 数据库名（由 run_sql.sh 注入）
-- 说明：只需执行一次；重复执行安全（IF NOT EXISTS）
-- =============================================================================

CREATE DATABASE IF NOT EXISTS ${db}
COMMENT 'Gmall 电商离线数仓'
LOCATION '${hiveconf:warehouse_dir}/${db}.db';

USE ${db};

-- 动态分区（DWD/DIM 中大量使用 partition(dt) 动态分区写法）
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;
SET hive.exec.max.dynamic.partitions=10000;
SET hive.exec.max.dynamic.partitions.pernode=1000;

-- 输出与小文件合并
SET hive.merge.mapfiles=true;
SET hive.merge.mapredfiles=true;
SET hive.merge.size.per.task=268435456;
SET hive.merge.smallfiles.avgsize=134217728;

-- 压缩
SET hive.exec.compress.output=true;
SET mapreduce.output.fileoutputformat.compress.codec=org.apache.hadoop.io.compress.SnappyCodec;
