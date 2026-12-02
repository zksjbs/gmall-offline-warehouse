#!/usr/bin/env bash
# 一键启停整条采集链路（顺序有依赖，勿调整）
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
BIN="${ROOT}/scripts/cluster"
case "${1:-}" in
  start)
    log "==================== 启动集群 ===================="
    "${BIN}/zk.sh"  start
    "${BIN}/hdp.sh" start
    "${BIN}/kf.sh"  start
    "${BIN}/f1.sh"  start
    "${BIN}/f2.sh"  start
    "${BIN}/f3.sh"  start
    "${BIN}/mxw.sh" start
    log "全部组件启动完成"
    ;;
  stop)
    log "==================== 停止集群 ===================="
    "${BIN}/mxw.sh" stop
    "${BIN}/f3.sh"  stop
    "${BIN}/f2.sh"  stop
    "${BIN}/f1.sh"  stop
    "${BIN}/kf.sh"  stop
    "${BIN}/hdp.sh" stop
    "${BIN}/zk.sh"  stop
    log "全部组件已停止"
    ;;
  *) die "用法: cluster.sh start|stop" ;;
esac
