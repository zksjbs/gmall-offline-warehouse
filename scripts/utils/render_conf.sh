#!/usr/bin/env bash
# 把配置模板中的 ${VAR} 占位符渲染为 env.sh 中的实际值
# 用法：scripts/utils/render_conf.sh flume/kafka_to_hdfs_log.conf > /tmp/kafka_to_hdfs_log.conf
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT}/scripts/utils/env.sh"
TEMPLATE="${1:-}"
[[ -n "${TEMPLATE}" && -f "${TEMPLATE}" ]] || { echo "用法: $0 <模板文件>" >&2; exit 1; }
export KAFKA_BOOTSTRAP HDFS_DEFAULT_FS HDFS_ORIGIN_ROOT HDFS_WAREHOUSE_DIR \
       TOPIC_LOG TOPIC_DB MYSQL_HOST MYSQL_PORT MYSQL_USER MYSQL_PASSWORD \
       MYSQL_DB HIVE_METASTORE_DB HIVE_DB
envsubst < "${TEMPLATE}"
