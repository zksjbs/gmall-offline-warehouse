-- =============================================================================
-- 文件：sql/03-dim/dim_date.sql
-- 层级：DIM 维度层
-- 包含：dim_date
-- 依赖：ODS 对应业务全量表
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_date ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_date
(
`date_id`    STRING COMMENT '日期ID',
`week_id`    STRING COMMENT '周ID,一年中的第几周',
`week_day`   STRING COMMENT '周几',
`day`         STRING COMMENT '每月的第几天',
`month`       STRING COMMENT '一年中的第几月',
`quarter`    STRING COMMENT '一年中的第几季度',
`year`        STRING COMMENT '年份',
`is_workday` STRING COMMENT '是否是工作日',
`holiday_id` STRING COMMENT '节假日'
) COMMENT '日期维度表'
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dim_date select * from tmp_dim_date_info;
（4）检查数据是否导入成功
select * from dim_date;
