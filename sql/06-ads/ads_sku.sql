-- =============================================================================
-- 文件：sql/06-ads/ads_sku.sql
-- 层级：ADS 应用数据层
-- 包含：ads_repeat_purchase_by_tm, ads_order_stats_by_tm, ads_order_stats_by_cate, ads_sku_cart_num_top3_by_cate, ads_sku_favor_count_top3_by_tm
-- 依赖：DWS 交易域商品粒度汇总表
-- 执行：scripts/hive/run_sql.sh 06-ads <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- ads_repeat_purchase_by_tm ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_repeat_purchase_by_tm
(
`recent_days`       BIGINT COMMENT '最近天数,30:最近30天',
`tm_id`              STRING COMMENT '品牌ID',
`tm_name`            STRING COMMENT '品牌名称',
`order_repeat_rate` DECIMAL(16, 2) COMMENT '复购率'
) COMMENT '最近30日各品牌复购率统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_repeat_purchase_by_tm PARTITION (dt='${do_date}')
select
'${do_date}',
30,
tm_id,
tm_name,
cast(sum(if(order_count>=2,1,0))/sum(if(order_count>=1,1,0)) as decimal(16,2))
from
(
select
user_id,
tm_id,
tm_name,
sum(order_count_30d) order_count
from dws_trade_user_sku_order_nd
where dt='${do_date}'
group by user_id, tm_id,tm_name
)t1
group by tm_id,tm_name;

-- ---------- ads_order_stats_by_tm ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_order_stats_by_tm
(
`recent_days`             BIGINT COMMENT '最近天数,1:最近1天,7:最近7天,30:最近30天',
`tm_id`                   STRING COMMENT '品牌ID',
`tm_name`                 STRING COMMENT '品牌名称',
`order_count`             BIGINT COMMENT '下单数',
`order_user_count`        BIGINT COMMENT '下单人数'
) COMMENT '各品牌商品下单统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_order_stats_by_tm PARTITION (dt='${do_date}')
select

recent_days,
tm_id,
tm_name,
order_count,
order_user_count
from
(
select
1 recent_days,
tm_id,
tm_name,
sum(order_count_1d) order_count,
count(distinct(user_id)) order_user_count
from dws_trade_user_sku_order_1d
where dt='${do_date}'
group by tm_id,tm_name
union all
select
recent_days,
tm_id,
tm_name,
sum(order_count),
count(distinct(if(order_count>0,user_id,null)))
from
(
select
recent_days,
user_id,
tm_id,
tm_name,
case recent_days
when 7 then order_count_7d
when 30 then order_count_30d
end order_count
from dws_trade_user_sku_order_nd lateral view explode(array(7,30)) tmp as recent_days
where dt='${do_date}'
)t1
group by recent_days,tm_id,tm_name
)odr;

-- ---------- ads_order_stats_by_cate ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_order_stats_by_cate
(
`recent_days`             BIGINT COMMENT '最近天数,1:最近1天,7:最近7天,30:最近30天',
`category1_id`            STRING COMMENT '一级品类ID',
`category1_name`          STRING COMMENT '一级品类名称',
`category2_id`            STRING COMMENT '二级品类ID',
`category2_name`          STRING COMMENT '二级品类名称',
`category3_id`            STRING COMMENT '三级品类ID',
`category3_name`          STRING COMMENT '三级品类名称',
`order_count`             BIGINT COMMENT '下单数',
`order_user_count`        BIGINT COMMENT '下单人数'
) COMMENT '各品类商品下单统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_order_stats_by_cate PARTITION (dt='${do_date}')
select

recent_days,
category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name,
order_count,
order_user_count
from
(
select
1 recent_days,
category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name,
sum(order_count_1d) order_count,
count(distinct(user_id)) order_user_count
from dws_trade_user_sku_order_1d
where dt='${do_date}'
group by category1_id,category1_name,category2_id,category2_name,category3_id,category3_name
union all
select
recent_days,
category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name,
sum(order_count),
count(distinct(if(order_count>0,user_id,null)))
from
(
select
recent_days,
user_id,
category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name,
case recent_days
when 7 then order_count_7d
when 30 then order_count_30d
end order_count
from dws_trade_user_sku_order_nd lateral view explode(array(7,30)) tmp as recent_days
where dt='${do_date}'
)t1
group by recent_days,category1_id,category1_name,category2_id,category2_name,category3_id,category3_name
)odr;

-- ---------- ads_sku_cart_num_top3_by_cate ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_sku_cart_num_top3_by_cate
(
`category1_id`   STRING COMMENT '一级品类ID',
`category1_name` STRING COMMENT '一级品类名称',
`category2_id`   STRING COMMENT '二级品类ID',
`category2_name` STRING COMMENT '二级品类名称',
`category3_id`   STRING COMMENT '三级品类ID',
`category3_name` STRING COMMENT '三级品类名称',
`sku_id`         STRING COMMENT 'SKU_ID',
`sku_name`       STRING COMMENT 'SKU名称',
`cart_num`       BIGINT COMMENT '购物车中商品数量',
`rk`             BIGINT COMMENT '排名'
) COMMENT '各品类商品购物车存量Top3'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_sku_cart_num_top3_by_cate PARTITION (dt='${do_date}')
select

category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name,
sku_id,
sku_name,
cart_num,
rk
from
(
select
sku_id,
sku_name,
category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name,
cart_num,
rank() over (partition by category1_id,category2_id,category3_id order by cart_num desc) rk
from
(
select
sku_id,
sum(sku_num) cart_num
from dwd_trade_cart_full
where dt='${do_date}'
group by sku_id
)cart
left join
(
select
id,
sku_name,
category1_id,
category1_name,
category2_id,
category2_name,
category3_id,
category3_name
from dim_sku_full
where dt='${do_date}'
)sku
on cart.sku_id=sku.id
)t1
where rk<=3;

-- ---------- ads_sku_favor_count_top3_by_tm ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_sku_favor_count_top3_by_tm
(
`tm_id`       STRING COMMENT '品牌ID',
`tm_name`     STRING COMMENT '品牌名称',
`sku_id`      STRING COMMENT 'SKU_ID',
`sku_name`    STRING COMMENT 'SKU名称',
`favor_count` BIGINT COMMENT '被收藏次数',
`rk`          BIGINT COMMENT '排名'
) COMMENT '各品牌商品收藏次数Top3'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_sku_favor_count_top3_by_tm PARTITION (dt='${do_date}')
select

tm_id,
tm_name,
sku_id,
sku_name,
favor_add_count_1d,
rk
from
(
select
tm_id,
tm_name,
sku_id,
sku_name,
favor_add_count_1d,
rank() over (partition by tm_id order by favor_add_count_1d desc) rk
from dws_interaction_sku_favor_add_1d
where dt='${do_date}'
)t1
where rk<=3;

