#!/usr/bin/env bash
# DataX 全量表同步：MySQL gmall -> HDFS /origin_data/gmall/db/{table}_full/{do_date}
# 用法：mysql_to_hdfs_full.sh <表名|all> [do_date]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"

TABLE="${1:-}"; do_date="$(resolve_do_date "${2:-}")"; assert_date "${do_date}"
[[ -n "${TABLE}" ]] || die "用法: $0 <表名|all> [do_date]"

import_data() {
  local table="$1"
  local target_dir="${HDFS_ORIGIN_ROOT}/db/${table}_full/${do_date}"
  local job="${DATAX_HOME}/job/import/gmall.${table}.json"
  [[ -f "${job}" ]] || die "缺少 DataX 作业配置：${job}"
  ensure_hdfs_dir "${target_dir}"
  log "同步 ${table} -> ${target_dir}"
  python "${DATAX_HOME}/bin/datax.py" \
    -p"-Dtargetdir=${target_dir} -Dmysql_host=${MYSQL_HOST} -Dmysql_port=${MYSQL_PORT} \
-Dmysql_username=${MYSQL_USER} -Dmysql_password=${MYSQL_PASSWORD} \
-Dmysql_database=${MYSQL_DB} -Dhdfs_default_fs=${HDFS_DEFAULT_FS}" \
    "${job}"
}

case "${TABLE}" in
  "activity_info") import_data "activity_info" ;;
  "activity_rule") import_data "activity_rule" ;;
  "base_category1") import_data "base_category1" ;;
  "base_category2") import_data "base_category2" ;;
  "base_category3") import_data "base_category3" ;;
  "base_dic") import_data "base_dic" ;;
  "base_province") import_data "base_province" ;;
  "base_region") import_data "base_region" ;;
  "base_trademark") import_data "base_trademark" ;;
  "cart_info") import_data "cart_info" ;;
  "coupon_info") import_data "coupon_info" ;;
  "sku_attr_value") import_data "sku_attr_value" ;;
  "sku_info") import_data "sku_info" ;;
  "sku_sale_attr_value") import_data "sku_sale_attr_value" ;;
  "spu_info") import_data "spu_info" ;;
  "promotion_pos") import_data "promotion_pos" ;;
  "promotion_refer") import_data "promotion_refer" ;;
  "all")
    import_data "activity_info"
    import_data "activity_rule"
    import_data "base_category1"
    import_data "base_category2"
    import_data "base_category3"
    import_data "base_dic"
    import_data "base_province"
    import_data "base_region"
    import_data "base_trademark"
    import_data "cart_info"
    import_data "coupon_info"
    import_data "sku_attr_value"
    import_data "sku_info"
    import_data "sku_sale_attr_value"
    import_data "spu_info"
    import_data "promotion_pos"
    import_data "promotion_refer"
    ;;
  *) die "未知表名：${TABLE}" ;;
esac
log "全量同步完成，do_date=${do_date}"
