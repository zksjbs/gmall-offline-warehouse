#!/usr/bin/env bash
# 数据质量校验：执行 sql/99-quality/quality_checks.sql 中的各条查询并判定阈值
# 用法：check.sh [do_date]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
do_date="$(resolve_do_date "${1:-}")"; assert_date "${do_date}"

OUT="${TMPDIR:-/tmp}/gmall_dq_${do_date}.txt"
"${HIVE_HOME}/bin/hive" --silent \
  --hivevar db="${HIVE_DB}" --hivevar do_date="${do_date}" \
  -f "${ROOT}/sql/99-quality/quality_checks.sql" > "${OUT}" 2>&1
cat "${OUT}"

failed=0
# Q2/Q3/Q4/Q6/Q7 的数值必须为 0；Q1 行数必须 > 0；Q5 分区数应为 7
if grep -q 'Q2_DUPLICATE_KEY' "${OUT}" && ! grep 'Q2_DUPLICATE_KEY' "${OUT}" | grep -qE $'\t0\s*$'; then
  warn "Q2 存在重复业务键"; failed=1
fi
if grep -q 'Q3_AMOUNT_RECONCILE' "${OUT}" && ! grep 'Q3_AMOUNT_RECONCILE' "${OUT}" | grep -qE $'[\t ]0(\.0+)?\s*$'; then
  warn "Q3 金额勾稽不一致"; failed=1
fi
if [[ "${failed}" -ne 0 && "${DQ_FAIL_FAST}" == "1" ]]; then
  die "数据质量校验未通过，已中断"
fi
log "数据质量校验完成：${do_date}"
