-- =============================================================================
-- 文件：sql/05-dwt/dwt_visitor_topic.sql
-- 层级：DWT 主题累计层（可选增强层）
-- 作用：访客（设备）主题累计宽表，收敛历史至今与近 30 日流量指标
-- 依赖：dwd_traffic_page_view_inc
-- 执行：scripts/hive/run_sql.sh 05-dwt dwt_visitor_topic.sql <do_date>
-- 参数：${do_date} 业务日期；${db} Hive 数据库
-- =============================================================================
USE ${db};

CREATE EXTERNAL TABLE IF NOT EXISTS dwt_visitor_topic
(
  `mid_id`              STRING COMMENT '设备/访客ID',
  `visit_date_first`    STRING COMMENT '历史至今首次访问日期',
  `visit_date_last`     STRING COMMENT '历史至今末次访问日期',
  `visit_days_td`       BIGINT COMMENT '历史至今访问天数',
  `page_view_count_td`  BIGINT COMMENT '历史至今页面浏览次数',
  `during_time_td`      BIGINT COMMENT '历史至今累计停留时长(ms)',
  `session_count_td`    BIGINT COMMENT '历史至今会话数',
  `page_view_count_30d` BIGINT COMMENT '近30日页面浏览次数',
  `visit_days_30d`      BIGINT COMMENT '近30日访问天数',
  `channel`             STRING COMMENT '最近一次渠道'
) COMMENT '访客主题累计宽表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwt_visitor_topic PARTITION (dt='${do_date}')
SELECT
  mid_id,
  MIN(date_id)                                                             AS visit_date_first,
  MAX(date_id)                                                             AS visit_date_last,
  COUNT(DISTINCT date_id)                                                  AS visit_days_td,
  COUNT(*)                                                                 AS page_view_count_td,
  SUM(COALESCE(during_time, 0))                                            AS during_time_td,
  COUNT(DISTINCT session_id)                                               AS session_count_td,
  SUM(IF(date_id >= date_add('${do_date}', -29), 1, 0))                    AS page_view_count_30d,
  COUNT(DISTINCT IF(date_id >= date_add('${do_date}', -29), date_id, NULL)) AS visit_days_30d,
  MAX(channel)                                                             AS channel
FROM dwd_traffic_page_view_inc
WHERE dt <= '${do_date}'
GROUP BY mid_id;
