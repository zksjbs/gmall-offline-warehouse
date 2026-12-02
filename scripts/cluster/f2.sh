#!/usr/bin/env bash
# 日志消费 Flume：Kafka topic_log -> HDFS（部署在消费节点）
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
CONF="${GMALL_HOME}/flume/kafka_to_hdfs_log.conf"
case "${1:-}" in
  start)
    ssh "${NODE_SLAVE2}" "source /etc/profile; nohup ${FLUME_HOME}/bin/flume-ng agent -n a1 -c ${FLUME_HOME}/conf -f ${CONF} > /dev/null 2>&1 &"
    log "日志消费 Flume 已启动"
    ;;
  stop)
    ssh "${NODE_SLAVE2}" "ps -ef | grep kafka_to_hdfs_log | grep -v grep | awk '{print \$2}' | xargs -r kill"
    ;;
  *) die "用法: f2.sh start|stop" ;;
esac
