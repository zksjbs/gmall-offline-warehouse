-- =============================================================================
-- 文件：sql/06-ads/ads_user.sql
-- 层级：ADS 应用数据层
-- 包含：ads_user_change, ads_user_retention, ads_user_stats, ads_user_action, ads_new_order_user_stats, ads_order_continuously_user_count
-- 依赖：DWS 用户域 / DWT 用户主题表
-- 执行：scripts/hive/run_sql.sh 06-ads <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- ads_user_change ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_user_change
(
`user_churn_count` BIGINT COMMENT '流失用户数',
`user_back_count`  BIGINT COMMENT '回流用户数'
) COMMENT '用户变动统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_user_change PARTITION (dt='${do_date}')
select
churn.dt,
user_churn_count,
user_back_count
from
(
select

count(*) user_churn_count
from dws_user_user_login_td
where dt='${do_date}'
and login_date_last=date_add('${do_date}',-7)
)churn
join
(
select

count(*) user_back_count
from
(
select
user_id,
login_date_last
from dws_user_user_login_td
where dt='${do_date}'
and login_date_last = '${do_date}'
)t1
join
(
select
user_id,
login_date_last login_date_previous
from dws_user_user_login_td
where dt=date_add('${do_date}',-1)
)t2
on t1.user_id=t2.user_id
where datediff(login_date_last,login_date_previous)>=8
)back
on churn.dt=back.dt;

-- ---------- ads_user_retention ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_user_retention
(
`create_date`     STRING COMMENT '用户新增日期',
`retention_day`   INT COMMENT '截至当前日期留存天数',
`retention_count` BIGINT COMMENT '留存用户数量',
`new_user_count`  BIGINT COMMENT '新增用户数量',
`retention_rate`  DECIMAL(16, 2) COMMENT '留存率'
) COMMENT '用户留存率'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_user_retention PARTITION (dt='${do_date}')
select 
login_date_first create_date,
datediff('${do_date}', login_date_first) retention_day,
sum(if(login_date_last = '${do_date}', 1, 0)) retention_count,
count(*) new_user_count,
cast(sum(if(login_date_last = '${do_date}', 1, 0)) / count(*) * 100 as decimal(16, 2)) retention_rate
from (
select user_id,
login_date_last,
login_date_first
from dws_user_user_login_td
where dt = '${do_date}'
and login_date_first >= date_add('${do_date}', -7)
and login_date_first < '${do_date}'
) t1
group by login_date_first;

-- ---------- ads_user_stats ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_user_stats
(
`recent_days`       BIGINT COMMENT '最近n日,1:最近1日,7:最近7日,30:最近30日',
`new_user_count`    BIGINT COMMENT '新增用户数',
`active_user_count` BIGINT COMMENT '活跃用户数'
) COMMENT '用户新增活跃统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_user_stats PARTITION (dt='${do_date}')
select 
recent_days,
sum(if(login_date_first >= date_add('${do_date}', -recent_days + 1), 1, 0)) new_user_count,
count(*) active_user_count
from dws_user_user_login_td lateral view explode(array(1, 7, 30)) tmp as recent_days
where dt = '${do_date}'
and login_date_last >= date_add('${do_date}', -recent_days + 1)
group by recent_days;

-- ---------- ads_user_action ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_user_action
(
`home_count`        BIGINT COMMENT '浏览首页人数',
`good_detail_count` BIGINT COMMENT '浏览商品详情页人数',
`cart_count`        BIGINT COMMENT '加购人数',
`order_count`       BIGINT COMMENT '下单人数',
`payment_count`     BIGINT COMMENT '支付人数'
) COMMENT '用户行为漏斗分析'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_user_action PARTITION (dt='${do_date}')
select

home_count,
good_detail_count,
cart_count,
order_count,
payment_count
from
(
select
1 recent_days,
sum(if(page_id='home',1,0)) home_count,
sum(if(page_id='good_detail',1,0)) good_detail_count
from dws_traffic_page_visitor_page_view_1d
where dt='${do_date}'
and page_id in ('home','good_detail')
)page
join
(
select
1 recent_days,
count(*) cart_count
from dws_trade_user_cart_add_1d
where dt='${do_date}'
)cart
on page.recent_days=cart.recent_days
join
(
select
1 recent_days,
count(*) order_count
from dws_trade_user_order_1d
where dt='${do_date}'
)ord
on page.recent_days=ord.recent_days
join
(
select
1 recent_days,
count(*) payment_count
from dws_trade_user_payment_1d
where dt='${do_date}'
)pay
on page.recent_days=pay.recent_days;

-- ---------- ads_new_order_user_stats ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_new_order_user_stats
(
`recent_days`          BIGINT COMMENT '最近天数,1:最近1天,7:最近7天,30:最近30天',
`new_order_user_count` BIGINT COMMENT '新增下单人数'
) COMMENT '新增下单用户统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_new_order_user_stats PARTITION (dt='${do_date}')
select

recent_days,
count(*) new_order_user_count
from dws_trade_user_order_td lateral view explode(array(1,7,30)) tmp as recent_days
where dt='${do_date}'
and order_date_first>=date_add('${do_date}',-recent_days+1)
group by recent_days;

-- ---------- ads_order_continuously_user_count ----------
CREATE EXTERNAL TABLE IF NOT EXISTS ads_order_continuously_user_count
(
`recent_days`                   BIGINT COMMENT '最近天数,7:最近7天',
`order_continuously_user_count` BIGINT COMMENT '连续3日下单用户数'
) COMMENT '最近7日内连续3日下单用户数统计'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE ads_order_continuously_user_count PARTITION (dt='${do_date}')
select
'${do_date}',
7,
count(distinct(user_id))
from
(
select
user_id,
datediff(lead(dt,2,'9999-12-31') over(partition by user_id order by dt),dt) diff
from dws_trade_user_order_1d
where dt>=date_add('${do_date}',-6)
)t1
where diff=2;

