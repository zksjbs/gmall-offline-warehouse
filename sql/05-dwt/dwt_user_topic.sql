-- =============================================================================
-- 文件：sql/05-dwt/dwt_user_topic.sql
-- 层级：DWT 主题累计层（本仓库在标准五层之上新增的可选增强层）
-- 作用：把分散在 DWS 各主题的用户级累计指标收敛成一张用户主题宽表
-- 依赖：dws_trade_user_order_td、dws_user_user_login_td、dws_trade_user_payment_1d
-- 执行：scripts/hive/run_sql.sh 05-dwt dwt_user_topic.sql <do_date>
-- 参数：${do_date} 业务日期；${db} Hive 数据库
-- 说明：ADS 层当前仍直接基于 DWS，本表供自定义分析与后续指标下沉使用
-- =============================================================================
USE ${db};

CREATE EXTERNAL TABLE IF NOT EXISTS dwt_user_topic
(
  `user_id`             STRING COMMENT '用户ID',
  `order_date_first`    STRING COMMENT '历史至今首次下单日期',
  `order_date_last`     STRING COMMENT '历史至今末次下单日期',
  `order_count_td`      BIGINT COMMENT '历史至今下单次数',
  `order_num_td`        BIGINT COMMENT '历史至今购买件数',
  `order_amount_td`     DECIMAL(16,2) COMMENT '历史至今下单金额',
  `payment_amount_30d`  DECIMAL(16,2) COMMENT '近30日支付金额',
  `login_date_first`    STRING COMMENT '历史至今首次登录日期',
  `login_date_last`     STRING COMMENT '历史至今末次登录日期',
  `login_count_td`      BIGINT COMMENT '历史至今登录次数',
  `payment_days_30d`    BIGINT COMMENT '近30日发生支付的天数'
) COMMENT '用户主题累计宽表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwt_user_topic PARTITION (dt='${do_date}')
SELECT
  COALESCE(o.user_id, l.user_id, p.user_id)                       AS user_id,
  o.order_date_first,
  o.order_date_last,
  COALESCE(o.order_count_td, 0)                                  AS order_count_td,
  COALESCE(o.order_num_td, 0)                                    AS order_num_td,
  COALESCE(o.total_amount_td, 0)                                 AS order_amount_td,
  COALESCE(p.payment_amount_30d, 0)                              AS payment_amount_30d,
  l.login_date_first,
  l.login_date_last,
  COALESCE(l.login_count_td, 0)                                  AS login_count_td,
  COALESCE(p.payment_days_30d, 0)                                AS payment_days_30d
FROM
(
  SELECT user_id, order_date_first, order_date_last, order_count_td,
         order_num_td, total_amount_td
  FROM dws_trade_user_order_td
  WHERE dt = '${do_date}'
) o
FULL OUTER JOIN
(
  SELECT user_id, login_date_first, login_date_last, login_count_td
  FROM dws_user_user_login_td
  WHERE dt = '${do_date}'
) l ON o.user_id = l.user_id
FULL OUTER JOIN
(
  SELECT user_id,
         SUM(payment_amount_1d) AS payment_amount_30d,
         COUNT(DISTINCT dt)     AS payment_days_30d
  FROM dws_trade_user_payment_1d
  WHERE dt >= date_add('${do_date}', -29) AND dt <= '${do_date}'
  GROUP BY user_id
) p ON COALESCE(o.user_id, l.user_id) = p.user_id;
