#!/usr/bin/env bash
# Maxwell 启停（读取 MySQL binlog 写入 topic_db）
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
PID_CMD="ps -ef | grep 'maxwell' | grep -v grep | awk '{print \$2}'"
case "${1:-}" in
  start)
    ssh "${NODE_MASTER}" "source /etc/profile; nohup ${MAXWELL_HOME}/bin/maxwell --config ${MAXWELL_HOME}/config.properties > ${MAXWELL_HOME}/maxwell.log 2>&1 &"
    log "Maxwell 已启动"
    ;;
  stop)
    ssh "${NODE_MASTER}" "source /etc/profile; ${PID_CMD} | xargs -r kill"
    log "Maxwell 已停止"
    ;;
  restart) "$0" stop; sleep 2; "$0" start ;;
  *) die "用法: mxw.sh start|stop|restart" ;;
esac
