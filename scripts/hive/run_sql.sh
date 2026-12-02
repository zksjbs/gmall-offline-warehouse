#!/usr/bin/env bash
# 执行单个 SQL 文件
# 用法：run_sql.sh <层目录> <文件名> [do_date]
#   例：run_sql.sh 06-ads ads_user.sql 2022-06-08
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
LAYER="${1:-}"; FILE="${2:-}"
do_date="$(resolve_do_date "${3:-}")"; assert_date "${do_date}"
[[ -n "${LAYER}" && -n "${FILE}" ]] || die "用法: $0 <层目录> <文件名> [do_date]"
SQL="${ROOT}/sql/${LAYER}/${FILE}"
[[ -f "${SQL}" ]] || die "SQL 文件不存在：${SQL}"
run_hive_sql "${SQL}" "${do_date}"
log "SQL 执行成功：${LAYER}/${FILE} (${do_date})"
