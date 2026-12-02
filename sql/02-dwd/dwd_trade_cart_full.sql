-- =============================================================================
-- 文件：sql/02-dwd/dwd_trade_cart_full.sql
-- 层级：DWD 明细数据层
-- 包含：dwd_trade_cart_full
-- 依赖：ODS 层对应日志表/业务表 + DIM 维度表
-- 执行：scripts/hive/run_sql.sh 02-dwd <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dwd_trade_cart_full ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dwd_trade_cart_full
(
`id`         STRING COMMENT '编号',
`user_id`   STRING COMMENT '用户ID',
`sku_id`    STRING COMMENT 'SKU_ID',
`sku_name`  STRING COMMENT '商品名称',
`sku_num`   BIGINT COMMENT '现存商品件数'
) COMMENT '交易域购物车周期快照事实表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwd_trade_cart_full partition(dt='${do_date}')
select
id,
user_id,
sku_id,
sku_name,
sku_num
from ods_cart_info_full
where dt='${do_date}'
and is_ordered='0';
