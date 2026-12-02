-- =============================================================================
-- 文件：sql/03-dim/dim_coupon_full.sql
-- 层级：DIM 维度层
-- 包含：dim_coupon_full
-- 依赖：ODS 对应业务全量表
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_coupon_full ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_coupon_full
(
`id`                  STRING COMMENT '优惠券编号',
`coupon_name`       STRING COMMENT '优惠券名称',
`coupon_type_code` STRING COMMENT '优惠券类型编码',
`coupon_type_name` STRING COMMENT '优惠券类型名称',
`condition_amount` DECIMAL(16, 2) COMMENT '满额数',
`condition_num`     BIGINT COMMENT '满件数',
`activity_id`       STRING COMMENT '活动编号',
`benefit_amount`   DECIMAL(16, 2) COMMENT '减免金额',
`benefit_discount` DECIMAL(16, 2) COMMENT '折扣',
`benefit_rule`     STRING COMMENT '优惠规则:满元*减*元，满*件打*折',
`create_time`       STRING COMMENT '创建时间',
`range_type_code`  STRING COMMENT '优惠范围类型编码',
`range_type_name`  STRING COMMENT '优惠范围类型名称',
`limit_num`         BIGINT COMMENT '最多领取次数',
`taken_count`       BIGINT COMMENT '已领取次数',
`start_time`        STRING COMMENT '可以领取的开始时间',
`end_time`          STRING COMMENT '可以领取的结束时间',
`operate_time`      STRING COMMENT '修改时间',
`expire_time`       STRING COMMENT '过期时间'
) COMMENT '优惠券维度表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dim_coupon_full partition(dt='${do_date}')
select
id,
coupon_name,
coupon_type,
coupon_dic.dic_name,
condition_amount,
condition_num,
activity_id,
benefit_amount,
benefit_discount,
case coupon_type
when '3201' then concat('满',condition_amount,'元减',benefit_amount,'元')
when '3202' then concat('满',condition_num,'件打', benefit_discount,' 折')
when '3203' then concat('减',benefit_amount,'元')
end benefit_rule,
create_time,
range_type,
range_dic.dic_name,
limit_num,
taken_count,
start_time,
end_time,
operate_time,
expire_time
from
(
select
id,
coupon_name,
coupon_type,
condition_amount,
condition_num,
activity_id,
benefit_amount,
benefit_discount,
create_time,
range_type,
limit_num,
taken_count,
start_time,
end_time,
operate_time,
expire_time
from ods_coupon_info_full
where dt='${do_date}'
)ci
left join
(
select
dic_code,
dic_name
from ods_base_dic_full
where dt='${do_date}'
and parent_code='32'
)coupon_dic
on ci.coupon_type=coupon_dic.dic_code
left join
(
select
dic_code,
dic_name
from ods_base_dic_full
where dt='${do_date}'
and parent_code='33'
)range_dic
on ci.range_type=range_dic.dic_code;
