#!/usr/bin/env bash
# 把 HDFS 原始目录零拷贝挂载为 ODS 分区（替代 LOAD DATA，支持幂等重跑）
# 用法：hdfs_to_ods.sh [do_date] [--refresh]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
do_date="$(resolve_do_date "${1:-}")"; assert_date "${do_date}"

# 检查原始数据是否就绪
for p in "log/topic_log/${do_date}" "db/order_info_inc/${do_date}" "db/activity_info_full/${do_date}"; do
  if ! "${HADOOP_HOME}/bin/hadoop" fs -test -e "${HDFS_ORIGIN_ROOT}/${p}" >/dev/null 2>&1; then
    warn "原始路径不存在：${HDFS_ORIGIN_ROOT}/${p}（请先执行同步脚本）"
  fi
done

if [[ "${2:-}" == "--refresh" ]]; then
  log "刷新模式：先删除当天 ODS 分区再重新挂载"
  "${HIVE_HOME}/bin/hive" --hivevar db="${HIVE_DB}" --hivevar do_date="${do_date}" \
    -e "USE ${HIVE_DB}; ALTER TABLE ods_log_inc DROP IF EXISTS PARTITION (dt='${do_date}');"
fi

run_hive_sql "${ROOT}/sql/01-ods/04_hdfs_to_ods.sql" "${do_date}"
log "ODS 分区挂载完成：${do_date}"
