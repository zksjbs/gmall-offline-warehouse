-- =============================================================================
-- 文件：sql/02-dwd/dwd_trade_cart_add_inc.sql
-- 层级：DWD 明细数据层
-- 包含：dwd_trade_cart_add_inc
-- 依赖：ODS 层对应日志表/业务表 + DIM 维度表
-- 执行：scripts/hive/run_sql.sh 02-dwd <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dwd_trade_cart_add_inc ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dwd_trade_cart_add_inc
(
`id`                  STRING COMMENT '编号',
`user_id`            STRING COMMENT '用户ID',
`sku_id`             STRING COMMENT 'SKU_ID',
`date_id`            STRING COMMENT '日期ID',
`create_time`        STRING COMMENT '加购时间',
`sku_num`            BIGINT COMMENT '加购物车件数'
) COMMENT '交易域加购事务事实表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwd_trade_cart_add_inc partition (dt)
select
data.id,
data.user_id,
data.sku_id,
date_format(data.create_time,'yyyy-MM-dd') date_id,
data.create_time,
data.sku_num,
date_format(data.create_time, 'yyyy-MM-dd')
from ods_cart_info_inc
where dt = '${do_date}'
and type = 'bootstrap-insert';
