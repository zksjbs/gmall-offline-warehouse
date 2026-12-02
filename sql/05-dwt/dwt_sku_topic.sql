-- =============================================================================
-- 文件：sql/05-dwt/dwt_sku_topic.sql
-- 层级：DWT 主题累计层（可选增强层）
-- 作用：商品主题累计宽表，收敛历史至今与近 7/30 日销售指标
-- 依赖：dws_trade_user_sku_order_1d
-- 执行：scripts/hive/run_sql.sh 05-dwt dwt_sku_topic.sql <do_date>
-- 参数：${do_date} 业务日期；${db} Hive 数据库
-- =============================================================================
USE ${db};

CREATE EXTERNAL TABLE IF NOT EXISTS dwt_sku_topic
(
  `sku_id`              STRING COMMENT 'SKU_ID',
  `sku_name`            STRING COMMENT 'SKU名称',
  `tm_id`               STRING COMMENT '品牌ID',
  `tm_name`             STRING COMMENT '品牌名称',
  `category3_id`        STRING COMMENT '三级品类ID',
  `category3_name`      STRING COMMENT '三级品类名称',
  `order_count_td`      BIGINT COMMENT '历史至今下单次数',
  `order_num_td`        BIGINT COMMENT '历史至今下单件数',
  `order_amount_td`     DECIMAL(16,2) COMMENT '历史至今下单金额',
  `order_num_7d`        BIGINT COMMENT '近7日下单件数',
  `order_num_30d`       BIGINT COMMENT '近30日下单件数',
  `order_amount_30d`    DECIMAL(16,2) COMMENT '近30日下单金额',
  `user_count_td`       BIGINT COMMENT '历史至今下单用户数'
) COMMENT '商品主题累计宽表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwt_sku_topic PARTITION (dt='${do_date}')
SELECT
  sku_id,
  MAX(sku_name)                                                             AS sku_name,
  MAX(tm_id)                                                                AS tm_id,
  MAX(tm_name)                                                              AS tm_name,
  MAX(category3_id)                                                         AS category3_id,
  MAX(category3_name)                                                       AS category3_name,
  SUM(order_count_1d)                                                       AS order_count_td,
  SUM(order_num_1d)                                                         AS order_num_td,
  SUM(order_total_amount_1d)                                                AS order_amount_td,
  SUM(IF(dt >= date_add('${do_date}', -6),  order_num_1d, 0))               AS order_num_7d,
  SUM(IF(dt >= date_add('${do_date}', -29), order_num_1d, 0))               AS order_num_30d,
  SUM(IF(dt >= date_add('${do_date}', -29), order_total_amount_1d, 0))      AS order_amount_30d,
  COUNT(DISTINCT user_id)                                                   AS user_count_td
FROM dws_trade_user_sku_order_1d
WHERE dt <= '${do_date}'
GROUP BY sku_id;
