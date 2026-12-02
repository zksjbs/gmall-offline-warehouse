#!/usr/bin/env bash
# 日志采集 Flume：日志文件 -> Kafka topic_log（部署在采集节点）
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
CONF="${GMALL_HOME}/flume/file_to_kafka.conf"
case "${1:-}" in
  start)
    ssh "${NODE_MASTER}" "source /etc/profile; nohup ${FLUME_HOME}/bin/flume-ng agent -n a1 -c ${FLUME_HOME}/conf -f ${CONF} > /dev/null 2>&1 &"
    log "日志采集 Flume 已启动"
    ;;
  stop)
    ssh "${NODE_MASTER}" "ps -ef | grep file_to_kafka | grep -v grep | awk '{print \$2}' | xargs -r kill"
    ;;
  *) die "用法: f1.sh start|stop" ;;
esac
