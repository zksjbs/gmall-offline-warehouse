-- =============================================================================
-- 文件：sql/01-ods/04_hdfs_to_ods.sql
-- 层级：ODS 原始数据层
-- 作用：把 HDFS 原始目录「零拷贝挂载」为 ODS 分区，替代 LOAD DATA
-- 执行：scripts/hive/hdfs_to_ods.sh <do_date>
-- 参数：${do_date} 业务日期；${origin_root} HDFS 原始根目录（run_sql.sh 注入）
--
-- 优化说明：
--   原始教程使用 LOAD DATA INPATH，会把原始文件从 /origin_data 移动到 warehouse，
--   导致同一天无法重跑（需重新同步）。本仓库改用 ALTER TABLE ADD PARTITION ... LOCATION，
--   数据保留原位、可重复挂载，天然幂等，也便于原始数据长期留存与回溯。
--   若同一天重新同步了数据，先执行 DROP PARTITION 再重新挂载即可。
-- =============================================================================
USE ${db};

-- ---------- 用户行为日志 ----------
ALTER TABLE ods_log_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}')
  LOCATION '${origin_root}/log/topic_log/${do_date}';

-- ---------- 17 张全量业务表（DataX） ----------
ALTER TABLE ods_activity_info_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/activity_info_full/${do_date}';
ALTER TABLE ods_activity_rule_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/activity_rule_full/${do_date}';
ALTER TABLE ods_base_category1_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/base_category1_full/${do_date}';
ALTER TABLE ods_base_category2_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/base_category2_full/${do_date}';
ALTER TABLE ods_base_category3_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/base_category3_full/${do_date}';
ALTER TABLE ods_base_dic_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/base_dic_full/${do_date}';
ALTER TABLE ods_base_province_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/base_province_full/${do_date}';
ALTER TABLE ods_base_region_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/base_region_full/${do_date}';
ALTER TABLE ods_base_trademark_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/base_trademark_full/${do_date}';
ALTER TABLE ods_cart_info_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/cart_info_full/${do_date}';
ALTER TABLE ods_coupon_info_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/coupon_info_full/${do_date}';
ALTER TABLE ods_sku_attr_value_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/sku_attr_value_full/${do_date}';
ALTER TABLE ods_sku_info_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/sku_info_full/${do_date}';
ALTER TABLE ods_sku_sale_attr_value_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/sku_sale_attr_value_full/${do_date}';
ALTER TABLE ods_spu_info_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/spu_info_full/${do_date}';
ALTER TABLE ods_promotion_pos_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/promotion_pos_full/${do_date}';
ALTER TABLE ods_promotion_refer_full ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/promotion_refer_full/${do_date}';

-- ---------- 13 张增量业务表（Maxwell + Flume） ----------
ALTER TABLE ods_cart_info_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/cart_info_inc/${do_date}';
ALTER TABLE ods_comment_info_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/comment_info_inc/${do_date}';
ALTER TABLE ods_coupon_use_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/coupon_use_inc/${do_date}';
ALTER TABLE ods_favor_info_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/favor_info_inc/${do_date}';
ALTER TABLE ods_order_detail_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/order_detail_inc/${do_date}';
ALTER TABLE ods_order_detail_activity_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/order_detail_activity_inc/${do_date}';
ALTER TABLE ods_order_detail_coupon_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/order_detail_coupon_inc/${do_date}';
ALTER TABLE ods_order_info_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/order_info_inc/${do_date}';
ALTER TABLE ods_order_refund_info_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/order_refund_info_inc/${do_date}';
ALTER TABLE ods_order_status_log_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/order_status_log_inc/${do_date}';
ALTER TABLE ods_payment_info_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/payment_info_inc/${do_date}';
ALTER TABLE ods_refund_payment_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/refund_payment_inc/${do_date}';
ALTER TABLE ods_user_info_inc ADD IF NOT EXISTS PARTITION (dt='${do_date}') LOCATION '${origin_root}/db/user_info_inc/${do_date}';
