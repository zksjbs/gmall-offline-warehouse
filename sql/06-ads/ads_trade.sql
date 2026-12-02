-- =============================================================================
-- 文件：sql/06-ads/ads_trade.sql
-- 层级：ADS 应用数据层
-- 包含：ads_order_to_pay_interval_avg, ads_order_by_province, ads_coupon_stats
-- 依赖：DWD 交易流程 / DWS 省份与优惠券汇总表
-- 执行：scripts/hive/run_sql.sh 06-ads <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- ads_order_to_pay_interval_avg ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_order_to_pay_interval_avg
(
`order_to_pay_interval_avg` BIGINT COMMENT '下单到支付时间间隔平均值,单位为秒'
) COMMENT '下单到支付时间间隔平均值统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_order_to_pay_interval_avg PARTITION (dt='${do_date}')
select
'${do_date}',
cast(avg(to_unix_timestamp(payment_time)-to_unix_timestamp(order_time)) as bigint)
from dwd_trade_trade_flow_acc
where dt in ('9999-12-31','${do_date}')
and payment_date_id='${do_date}';

-- ---------- ads_order_by_province ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_order_by_province
(
`recent_days`        BIGINT COMMENT '最近天数,1:最近1天,7:最近7天,30:最近30天',
`province_id`        STRING COMMENT '省份ID',
`province_name`      STRING COMMENT '省份名称',
`area_code`          STRING COMMENT '地区编码',
`iso_code`           STRING COMMENT '旧版国际标准地区编码，供可视化使用',
`iso_code_3166_2`    STRING COMMENT '新版国际标准地区编码，供可视化使用',
`order_count`        BIGINT COMMENT '订单数',
`order_total_amount` DECIMAL(16, 2) COMMENT '订单金额'
) COMMENT '各省份交易统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_order_by_province PARTITION (dt='${do_date}')
select

1 recent_days,
province_id,
province_name,
area_code,
iso_code,
iso_3166_2,
order_count_1d,
order_total_amount_1d
from dws_trade_province_order_1d
where dt='${do_date}'
union
select

recent_days,
province_id,
province_name,
area_code,
iso_code,
iso_3166_2,
case recent_days
when 7 then order_count_7d
when 30 then order_count_30d
end order_count,
case recent_days
when 7 then order_total_amount_7d
when 30 then order_total_amount_30d
end order_total_amount
from dws_trade_province_order_nd lateral view explode(array(7,30)) tmp as recent_days
where dt='${do_date}';

-- ---------- ads_coupon_stats ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_coupon_stats
(
`coupon_id`       STRING COMMENT '优惠券ID',
`coupon_name`     STRING COMMENT '优惠券名称',
`used_count`      BIGINT COMMENT '使用次数',
`used_user_count` BIGINT COMMENT '使用人数'
) COMMENT '优惠券使用统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_coupon_stats PARTITION (dt='${do_date}')
select

coupon_id,
coupon_name,
cast(sum(used_count_1d) as bigint),
cast(count(*) as bigint)
from dws_tool_user_coupon_coupon_used_1d
where dt='${do_date}'
group by coupon_id,coupon_name;

