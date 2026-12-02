-- =============================================================================
-- 文件：sql/02-dwd/dwd_trade_trade_flow_acc.sql
-- 层级：DWD 明细数据层
-- 包含：dwd_trade_trade_flow_acc
-- 依赖：ODS 层对应日志表/业务表 + DIM 维度表
-- 执行：scripts/hive/run_sql.sh 02-dwd <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dwd_trade_trade_flow_acc ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dwd_trade_trade_flow_acc
(
`order_id`               STRING COMMENT '订单ID',
`user_id`                STRING COMMENT '用户ID',
`province_id`           STRING COMMENT '省份ID',
`order_date_id`         STRING COMMENT '下单日期ID',
`order_time`             STRING COMMENT '下单时间',
`payment_date_id`        STRING COMMENT '支付日期ID',
`payment_time`           STRING COMMENT '支付时间',
`finish_date_id`         STRING COMMENT '确认收货日期ID',
`finish_time`             STRING COMMENT '确认收货时间',
`order_original_amount` DECIMAL(16, 2) COMMENT '下单原始价格',
`order_activity_amount` DECIMAL(16, 2) COMMENT '下单活动优惠分摊',
`order_coupon_amount`   DECIMAL(16, 2) COMMENT '下单优惠券优惠分摊',
`order_total_amount`    DECIMAL(16, 2) COMMENT '下单最终价格分摊',
`payment_amount`         DECIMAL(16, 2) COMMENT '支付金额'
) COMMENT '交易域交易流程累积快照事实表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwd_trade_trade_flow_acc partition(dt)
select
oi.id,
user_id,
province_id,
date_format(create_time,'yyyy-MM-dd'),
create_time,
date_format(callback_time,'yyyy-MM-dd'),
callback_time,
date_format(finish_time,'yyyy-MM-dd'),
finish_time,
original_total_amount,
activity_reduce_amount,
coupon_reduce_amount,
total_amount,
nvl(payment_amount,0.0),
nvl(date_format(finish_time,'yyyy-MM-dd'),'9999-12-31')
from
(
select
data.id,
data.user_id,
data.province_id,
data.create_time,
data.original_total_amount,
data.activity_reduce_amount,
data.coupon_reduce_amount,
data.total_amount
from ods_order_info_inc
where dt='${do_date}'
and type='bootstrap-insert'
)oi
left join
(
select
data.order_id,
data.callback_time,
data.total_amount payment_amount
from ods_payment_info_inc
where dt='${do_date}'
and type='bootstrap-insert'
and data.payment_status='1602'
)pi
on oi.id=pi.order_id
left join
(
select
data.order_id,
data.create_time finish_time
from ods_order_status_log_inc
where dt='${do_date}'
and type='bootstrap-insert'
and data.order_status='1004'
)log
on oi.id=log.order_id;
