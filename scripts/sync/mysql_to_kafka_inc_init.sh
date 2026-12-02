#!/usr/bin/env bash
# 增量表首日全量初始化：使用 Maxwell bootstrap 把存量数据灌入 Kafka
# ⚠️ 只需在首次部署或清空增量数据后执行一次
# 用法：mysql_to_kafka_inc_init.sh <表名|all>
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
TABLE="${1:-}"
[[ -n "${TABLE}" ]] || die "用法: $0 <表名|all>"

bootstrap() {
  log "bootstrap ${1}"
  "${MAXWELL_HOME}/bin/maxwell-bootstrap" \
    --database "${MYSQL_DB}" --table "$1" \
    --config "${MAXWELL_HOME}/config.properties"
}

case "${TABLE}" in
  "cart_info") import_data "cart_info" ;;
  "comment_info") import_data "comment_info" ;;
  "coupon_use") import_data "coupon_use" ;;
  "favor_info") import_data "favor_info" ;;
  "order_detail") import_data "order_detail" ;;
  "order_detail_activity") import_data "order_detail_activity" ;;
  "order_detail_coupon") import_data "order_detail_coupon" ;;
  "order_info") import_data "order_info" ;;
  "order_refund_info") import_data "order_refund_info" ;;
  "order_status_log") import_data "order_status_log" ;;
  "payment_info") import_data "payment_info" ;;
  "refund_payment") import_data "refund_payment" ;;
  "user_info") import_data "user_info" ;;
  "all")
    bootstrap "cart_info"
    bootstrap "comment_info"
    bootstrap "coupon_use"
    bootstrap "favor_info"
    bootstrap "order_detail"
    bootstrap "order_detail_activity"
    bootstrap "order_detail_coupon"
    bootstrap "order_info"
    bootstrap "order_refund_info"
    bootstrap "order_status_log"
    bootstrap "payment_info"
    bootstrap "refund_payment"
    bootstrap "user_info"
    ;;
  *) die "未知表名：${TABLE}" ;;
esac
log "增量表首日初始化任务已提交（数据经 Kafka 由 f3.sh 落到 HDFS）"
