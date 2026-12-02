-- =============================================================================
-- 文件：sql/04-dws/dws_td.sql
-- 层级：DWS 轻度汇总层
-- 包含：dws_trade_user_order_td, dws_user_user_login_td
-- 依赖：历史至今累计（含首日装载逻辑）
-- 执行：scripts/hive/run_sql.sh 04-dws <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dws_trade_user_order_td ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dws_trade_user_order_td
(
`user_id`                   STRING COMMENT '用户ID',
`order_date_first`          STRING COMMENT '历史至今首次下单日期',
`order_date_last`           STRING COMMENT '历史至今末次下单日期',
`order_count_td`            BIGINT COMMENT '历史至今下单次数',
`order_num_td`              BIGINT COMMENT '历史至今购买商品件数',
`original_amount_td`        DECIMAL(16, 2) COMMENT '历史至今下单原始金额',
`activity_reduce_amount_td` DECIMAL(16, 2) COMMENT '历史至今下单活动优惠金额',
`coupon_reduce_amount_td`   DECIMAL(16, 2) COMMENT '历史至今下单优惠券优惠金额',
`total_amount_td`           DECIMAL(16, 2) COMMENT '历史至今下单最终金额'
) COMMENT '交易域用户粒度订单历史至今汇总表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dws_trade_user_order_td partition(dt='${do_date}')
select
user_id,
min(dt) order_date_first,
max(dt) order_date_last,
sum(order_count_1d) order_count,
sum(order_num_1d) order_num,
sum(order_original_amount_1d) original_amount,
sum(activity_reduce_amount_1d) activity_reduce_amount,
sum(coupon_reduce_amount_1d) coupon_reduce_amount,
sum(order_total_amount_1d) total_amount
from dws_trade_user_order_1d
group by user_id;

-- ---------- dws_user_user_login_td ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dws_user_user_login_td
(
`user_id`          STRING COMMENT '用户ID',
`login_date_last`  STRING COMMENT '历史至今末次登录日期',
`login_date_first` STRING COMMENT '历史至今首次登录日期',
`login_count_td`   BIGINT COMMENT '历史至今累计登录次数'
) COMMENT '用户域用户粒度登录历史至今汇总表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dws_user_user_login_td partition (dt = '${do_date}')
select u.id                                                         user_id,
nvl(login_date_last, date_format(create_time, 'yyyy-MM-dd')) login_date_last,
date_format(create_time, 'yyyy-MM-dd')                       login_date_first,
nvl(login_count_td, 1)                                       login_count_td
from (
select id,
create_time
from dim_user_zip
where dt = '9999-12-31'
) u
left join
(
select user_id,
max(dt)  login_date_last,
count(*) login_count_td
from dwd_user_login_inc
group by user_id
) l
on u.id = l.user_id;
