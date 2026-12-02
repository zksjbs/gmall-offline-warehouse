-- =============================================================================
-- 文件：sql/99-quality/quality_checks.sql
-- 层级：数据质量
-- 作用：跑批后的核心校验集合，由 scripts/quality/check.sh 逐条执行并判定
-- 执行：scripts/quality/check.sh <do_date>
-- 参数：${do_date} 业务日期；${db} Hive 数据库
-- 判定：check.sh 捕获每条查询的数值结果，与阈值比较，任一失败即返回非 0
-- =============================================================================
USE ${db};

-- Q1 关键分区行数（为 0 说明同步或装载失败）
SELECT 'Q1_ROW_COUNT' AS check_id,
       (SELECT COUNT(*) FROM ods_log_inc          WHERE dt = '${do_date}') AS ods_log,
       (SELECT COUNT(*) FROM ods_order_info_inc   WHERE dt = '${do_date}') AS ods_order,
       (SELECT COUNT(*) FROM ods_user_info_inc    WHERE dt = '${do_date}') AS ods_user,
       (SELECT COUNT(*) FROM dwd_trade_order_detail_inc WHERE dt = '${do_date}') AS dwd_order,
       (SELECT COUNT(*) FROM ads_user_stats       WHERE dt = '${do_date}') AS ads_user;

-- Q2 事实表业务键唯一性（应全部为 0）
SELECT 'Q2_DUPLICATE_KEY' AS check_id,
       COUNT(*) - COUNT(DISTINCT id) AS dup_cnt
FROM dwd_trade_order_detail_inc
WHERE dt = '${do_date}';

-- Q3 金额勾稽：原始金额 = 活动减免 + 优惠券减免 + 最终金额（差异应为 0）
SELECT 'Q3_AMOUNT_RECONCILE' AS check_id,
       COALESCE(SUM(split_original_amount - split_activity_amount
                    - split_coupon_amount - split_total_amount), 0) AS diff
FROM dwd_trade_order_detail_inc
WHERE dt = '${do_date}';

-- Q4 维度关联完整率：订单明细中匹配不到商品维度的记录数（应为 0）
SELECT 'Q4_DIM_UNMATCHED' AS check_id,
       COUNT(*) AS unmatched_cnt
FROM dwd_trade_order_detail_inc d
LEFT JOIN (SELECT DISTINCT sku_id FROM dim_sku_full WHERE dt = '${do_date}') s
  ON d.sku_id = s.sku_id
WHERE d.dt = '${do_date}' AND s.sku_id IS NULL;

-- Q5 分区连续性：近 7 日 ODS 日志分区数（应为 7）
SELECT 'Q5_PARTITION_CONTINUITY' AS check_id,
       COUNT(DISTINCT dt) AS day_cnt
FROM ods_log_inc
WHERE dt BETWEEN date_add('${do_date}', -6) AND '${do_date}';

-- Q6 空值检查：下单事实表关键字段为空的记录数（应为 0）
SELECT 'Q6_NULL_CHECK' AS check_id,
       SUM(CASE WHEN order_id IS NULL OR order_id = ''
                  OR user_id  IS NULL OR user_id  = ''
                  OR sku_id   IS NULL OR sku_id   = '' THEN 1 ELSE 0 END) AS null_cnt
FROM dwd_trade_order_detail_inc
WHERE dt = '${do_date}';

-- Q7 ADS 指标合理性：新增活跃用户数不应为负
SELECT 'Q7_METRIC_SANITY' AS check_id,
       COALESCE(SUM(CASE WHEN new_user_count < 0 OR active_user_count < 0 THEN 1 ELSE 0 END), 0) AS bad_cnt
FROM ads_user_stats
WHERE dt = '${do_date}';
