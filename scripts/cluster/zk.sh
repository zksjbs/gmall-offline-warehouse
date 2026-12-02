#!/usr/bin/env bash
# ZooKeeper 集群启停
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
case "${1:-}" in
  start) for n in ${NODES}; do ssh "$n" "source /etc/profile; zkServer.sh start"; done ;;
  stop)  for n in ${NODES}; do ssh "$n" "source /etc/profile; zkServer.sh stop"; done ;;
  status) for n in ${NODES}; do ssh "$n" "source /etc/profile; zkServer.sh status"; done ;;
  *) die "用法: zk.sh start|stop|status" ;;
esac
