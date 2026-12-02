-- =============================================================================
-- 文件：sql/03-dim/dim_promotion_pos_full.sql
-- 层级：DIM 维度层
-- 包含：dim_promotion_pos_full
-- 依赖：ODS 对应业务全量表
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_promotion_pos_full ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_promotion_pos_full
(
`id`                 STRING COMMENT '营销坑位ID',
`pos_location`     STRING COMMENT '营销坑位位置',;

INSERT OVERWRITE TABLE dim_promotion_pos_full partition(dt='${do_date}')
select
`id`,
`pos_location`,
`pos_type`,
`promotion_type`,
`create_time`,
`operate_time`
from ods_promotion_pos_full
where dt='${do_date}';
