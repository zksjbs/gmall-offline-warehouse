#!/usr/bin/env bash
# Hadoop HDFS/YARN 集群启停
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
case "${1:-}" in
  start) "${HADOOP_HOME}/sbin/start-dfs.sh"; "${HADOOP_HOME}/sbin/start-yarn.sh" ;;
  stop)  "${HADOOP_HOME}/sbin/stop-yarn.sh";  "${HADOOP_HOME}/sbin/stop-dfs.sh" ;;
  *) die "用法: hdp.sh start|stop" ;;
esac
