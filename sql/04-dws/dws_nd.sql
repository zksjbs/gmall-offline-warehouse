-- =============================================================================
-- 文件：sql/04-dws/dws_nd.sql
-- 层级：DWS 轻度汇总层
-- 包含：dws_trade_user_sku_order_nd, dws_trade_province_order_nd
-- 依赖：最近 N 日窗口聚合（7/30 日）
-- 执行：scripts/hive/run_sql.sh 04-dws <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dws_trade_user_sku_order_nd ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dws_trade_user_sku_order_nd
(
`user_id`                     STRING COMMENT '用户ID',
`sku_id`                      STRING COMMENT 'SKU_ID',
`sku_name`                    STRING COMMENT 'SKU名称',
`category1_id`               STRING COMMENT '一级品类ID',
`category1_name`             STRING COMMENT '一级品类名称',
`category2_id`               STRING COMMENT '二级品类ID',
`category2_name`             STRING COMMENT '二级品类名称',
`category3_id`               STRING COMMENT '三级品类ID',
`category3_name`             STRING COMMENT '三级品类名称',
`tm_id`                       STRING COMMENT '品牌ID',
`tm_name`                     STRING COMMENT '品牌名称',
`order_count_7d`             STRING COMMENT '最近7日下单次数',
`order_num_7d`               BIGINT COMMENT '最近7日下单件数',
`order_original_amount_7d`   DECIMAL(16, 2) COMMENT '最近7日下单原始金额',
`activity_reduce_amount_7d`  DECIMAL(16, 2) COMMENT '最近7日活动优惠金额',
`coupon_reduce_amount_7d`    DECIMAL(16, 2) COMMENT '最近7日优惠券优惠金额',
`order_total_amount_7d`      DECIMAL(16, 2) COMMENT '最近7日下单最终金额',
`order_count_30d`            BIGINT COMMENT '最近30日下单次数',
`order_num_30d`              BIGINT COMMENT '最近30日下单件数',
`order_original_amount_30d`  DECIMAL(16, 2) COMMENT '最近30日下单原始金额',
`activity_reduce_amount_30d` DECIMAL(16, 2) COMMENT '最近30日活动优惠金额',
`coupon_reduce_amount_30d`   DECIMAL(16, 2) COMMENT '最近30日优惠券优惠金额',
`order_total_amount_30d`     DECIMAL(16, 2) COMMENT '最近30日下单最终金额'
) COMMENT '交易域用户商品粒度订单最近n日汇总表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dws_trade_user_sku_order_nd partition(dt='${do_date}')
select
user_id,
sku_id,
sku_name,
category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name,
tm_id,
tm_name,
sum(if(dt>=date_add('${do_date}',-6),order_count_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),order_num_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),order_original_amount_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),activity_reduce_amount_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),coupon_reduce_amount_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),order_total_amount_1d,0)),
sum(order_count_1d),
sum(order_num_1d),
sum(order_original_amount_1d),
sum(activity_reduce_amount_1d),
sum(coupon_reduce_amount_1d),
sum(order_total_amount_1d)
from dws_trade_user_sku_order_1d
where dt>=date_add('${do_date}',-29)
group by  user_id,sku_id,sku_name,category1_id,category1_name,category2_id,category2_name,category3_id,category3_name,tm_id,tm_name;

-- ---------- dws_trade_province_order_nd ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dws_trade_province_order_nd
(
`province_id`                STRING COMMENT '省份ID',
`province_name`              STRING COMMENT '省份名称',
`area_code`                  STRING COMMENT '地区编码',
`iso_code`                   STRING COMMENT '旧版国际标准地区编码',
`iso_3166_2`                 STRING COMMENT '新版国际标准地区编码',
`order_count_7d`             BIGINT COMMENT '最近7日下单次数',
`order_original_amount_7d`   DECIMAL(16, 2) COMMENT '最近7日下单原始金额',
`activity_reduce_amount_7d`  DECIMAL(16, 2) COMMENT '最近7日下单活动优惠金额',
`coupon_reduce_amount_7d`    DECIMAL(16, 2) COMMENT '最近7日下单优惠券优惠金额',
`order_total_amount_7d`      DECIMAL(16, 2) COMMENT '最近7日下单最终金额',
`order_count_30d`            BIGINT COMMENT '最近30日下单次数',
`order_original_amount_30d`  DECIMAL(16, 2) COMMENT '最近30日下单原始金额',
`activity_reduce_amount_30d` DECIMAL(16, 2) COMMENT '最近30日下单活动优惠金额',
`coupon_reduce_amount_30d`   DECIMAL(16, 2) COMMENT '最近30日下单优惠券优惠金额',
`order_total_amount_30d`     DECIMAL(16, 2) COMMENT '最近30日下单最终金额'
) COMMENT '交易域省份粒度订单最近n日汇总表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dws_trade_province_order_nd partition(dt='${do_date}')
select
province_id,
province_name,
area_code,
iso_code,
iso_3166_2,
sum(if(dt>=date_add('${do_date}',-6),order_count_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),order_original_amount_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),activity_reduce_amount_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),coupon_reduce_amount_1d,0)),
sum(if(dt>=date_add('${do_date}',-6),order_total_amount_1d,0)),
sum(order_count_1d),
sum(order_original_amount_1d),
sum(activity_reduce_amount_1d),
sum(coupon_reduce_amount_1d),
sum(order_total_amount_1d)
from dws_trade_province_order_1d
where dt>=date_add('${do_date}',-29)
and dt<='${do_date}'
group by province_id,province_name,area_code,iso_code,iso_3166_2;
