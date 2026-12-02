#!/usr/bin/env bash
# 每日全链路编排：ODS -> DIM -> DWD -> DWS -> DWT -> ADS -> 数据质量
# 用法：daily_load.sh [do_date] [层目录]
#   daily_load.sh 2022-06-08            # 全链路
#   daily_load.sh 2022-06-08 04-dws     # 只跑 DWS 层
set -euo pipefail
shopt -s nullglob
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
do_date="$(resolve_do_date "${1:-}")"; assert_date "${do_date}"
ONE_LAYER="${2:-}"

# 执行顺序说明：维度先于事实，DWD 先于 DWS，DWT 为可选增强层
LAYERS=(03-dim 02-dwd 04-dws 05-dwt 06-ads)
if [[ -n "${ONE_LAYER}" ]]; then LAYERS=("${ONE_LAYER}"); fi

log "==================== 开始跑批 ${do_date} ===================="
run_hive_sql "${ROOT}/sql/00-init/01-create-database.sql" "${do_date}"

if [[ -z "${ONE_LAYER}" ]]; then
  "${ROOT}/scripts/hive/hdfs_to_ods.sh" "${do_date}"
fi

for layer in "${LAYERS[@]}"; do
  dir="${ROOT}/sql/${layer}"
  [[ -d "${dir}" ]] || die "层目录不存在：${dir}"
  mapfile -t sqls < <(find "${dir}" -maxdepth 1 -name '*.sql' | sort)
  [[ ${#sqls[@]} -gt 0 ]] || die "${layer} 下没有 SQL 文件"
  for f in "${sqls[@]}"; do
    run_hive_sql "${f}" "${do_date}"
  done
done

if [[ -z "${ONE_LAYER}" ]]; then
  "${ROOT}/scripts/quality/check.sh" "${do_date}"
  if [[ "${MERGE_SMALL_FILES}" == "1" ]]; then
    log "小文件合并：见 docs/06-scheduling.md 中的可选 Hive 合并参数"
  fi
fi
log "==================== 跑批完成 ${do_date} ===================="
