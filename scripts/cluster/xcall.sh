#!/usr/bin/env bash
# 在集群所有节点执行同一条命令
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
CMD="$*"
[[ -n "${CMD}" ]] || die "用法: xcall.sh <命令>"
for node in ${NODES}; do
  echo "========== ${node} =========="
  ssh "${node}" "source /etc/profile; ${CMD}"
done
