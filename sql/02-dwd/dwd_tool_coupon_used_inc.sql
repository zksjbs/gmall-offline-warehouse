-- =============================================================================
-- 文件：sql/02-dwd/dwd_tool_coupon_used_inc.sql
-- 层级：DWD 明细数据层
-- 包含：dwd_tool_coupon_used_inc
-- 依赖：ODS 层对应日志表/业务表 + DIM 维度表
-- 执行：scripts/hive/run_sql.sh 02-dwd <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dwd_tool_coupon_used_inc ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dwd_tool_coupon_used_inc
(
`id`           STRING COMMENT '编号',
`coupon_id`    STRING COMMENT '优惠券ID',
`user_id`      STRING COMMENT '用户ID',
`order_id`     STRING COMMENT '订单ID',
`date_id`      STRING COMMENT '日期ID',
`payment_time` STRING COMMENT '使用(支付)时间'
) COMMENT '优惠券使用（支付）事务事实表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwd_tool_coupon_used_inc partition(dt)
select
data.id,
data.coupon_id,
data.user_id,
data.order_id,
date_format(data.used_time,'yyyy-MM-dd') date_id,
data.used_time,
date_format(data.used_time,'yyyy-MM-dd')
from ods_coupon_use_inc
where dt='${do_date}'
and type='bootstrap-insert'
and data.used_time is not null;
