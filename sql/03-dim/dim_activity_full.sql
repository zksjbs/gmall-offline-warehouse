-- =============================================================================
-- 文件：sql/03-dim/dim_activity_full.sql
-- 层级：DIM 维度层
-- 包含：dim_activity_full
-- 依赖：ODS 对应业务全量表
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_activity_full ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_activity_full
(
`activity_rule_id`   STRING COMMENT '活动规则ID',
`activity_id`         STRING COMMENT '活动ID',
`activity_name`       STRING COMMENT '活动名称',
`activity_type_code` STRING COMMENT '活动类型编码',
`activity_type_name` STRING COMMENT '活动类型名称',
`activity_desc`       STRING COMMENT '活动描述',
`start_time`           STRING COMMENT '开始时间',
`end_time`             STRING COMMENT '结束时间',
`create_time`          STRING COMMENT '创建时间',
`condition_amount`    DECIMAL(16, 2) COMMENT '满减金额',
`condition_num`       BIGINT COMMENT '满减件数',
`benefit_amount`      DECIMAL(16, 2) COMMENT '优惠金额',
`benefit_discount`   DECIMAL(16, 2) COMMENT '优惠折扣',
`benefit_rule`        STRING COMMENT '优惠规则',
`benefit_level`       STRING COMMENT '优惠级别'
) COMMENT '活动维度表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dim_activity_full partition(dt='${do_date}')
select
rule.id,
info.id,
activity_name,
rule.activity_type,
dic.dic_name,
activity_desc,
start_time,
end_time,
create_time,
condition_amount,
condition_num,
benefit_amount,
benefit_discount,
case rule.activity_type
when '3101' then concat('满',condition_amount,'元减',benefit_amount,'元')
when '3102' then concat('满',condition_num,'件打', benefit_discount,' 折')
when '3103' then concat('打', benefit_discount,'折')
end benefit_rule,
benefit_level
from
(
select
id,
activity_id,
activity_type,
condition_amount,
condition_num,
benefit_amount,
benefit_discount,
benefit_level
from ods_activity_rule_full
where dt='${do_date}'
)rule
left join
(
select
id,
activity_name,
activity_type,
activity_desc,
start_time,
end_time,
create_time
from ods_activity_info_full
where dt='${do_date}'
)info
on rule.activity_id=info.id
left join
(
select
dic_code,
dic_name
from ods_base_dic_full
where dt='${do_date}'
and parent_code='31'
)dic
on rule.activity_type=dic.dic_code;
