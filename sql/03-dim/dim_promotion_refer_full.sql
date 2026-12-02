-- =============================================================================
-- 文件：sql/03-dim/dim_promotion_refer_full.sql
-- 层级：DIM 维度层
-- 包含：dim_promotion_refer_full
-- 依赖：ODS 对应业务全量表
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_promotion_refer_full ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_promotion_refer_full
(
`id`                    STRING COMMENT '营销渠道ID',
`refer_name`          STRING COMMENT '营销渠道名称',
`create_time`         STRING COMMENT '创建时间',
`operate_time`        STRING COMMENT '修改时间'
) COMMENT '营销渠道维度表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dim_promotion_refer_full partition(dt='${do_date}')
select
`id`,
`refer_name`,
`create_time`,
`operate_time`
from ods_promotion_refer_full
where dt='${do_date}';
