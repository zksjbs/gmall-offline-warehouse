#!/usr/bin/env bash
# Kafka 集群启停（依赖 ZooKeeper 已启动）
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
start_one() { ssh "$1" "source /etc/profile; ${KAFKA_HOME}/bin/kafka-server-start.sh -daemon ${KAFKA_HOME}/config/server.properties"; }
stop_one()  { ssh "$1" "source /etc/profile; ${KAFKA_HOME}/bin/kafka-server-stop.sh"; }
case "${1:-}" in
  start) for n in ${NODES}; do start_one "$n"; done ;;
  stop)
    for n in ${NODES}; do stop_one "$n"; done
    # 等待 Kafka 进程完全退出（Kafka 停止是异步的）
    for i in $(seq 1 30); do
      cnt=0
      for n in ${NODES}; do cnt=$((cnt + $(ssh "$n" "jps | grep -c Kafka || true"))); done
      [[ ${cnt} -eq 0 ]] && break
      log "仍有 ${cnt} 个 Kafka 进程，等待..."
      sleep 1
    done ;;
  *) die "用法: kf.sh start|stop" ;;
esac
