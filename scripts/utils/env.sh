#!/usr/bin/env bash
# =============================================================================
# 全局配置与公共函数
#
# 用法：其他脚本统一 `source "$(dirname "$0")/../utils/env.sh"`
# 本地覆盖：复制为 env.local.sh 后修改（该文件已被 .gitignore 排除）
#
#   cp scripts/utils/env.sh scripts/utils/env.local.sh
#
# env.sh 会自动加载同目录的 env.local.sh，后者优先级更高。
# ⚠️ 本文件中所有口令均为占位符 CHANGE_ME，请勿提交真实凭据。
# =============================================================================
set -u

# ---------- 项目与组件安装路径 ----------
export GMALL_HOME="${GMALL_HOME:-/opt/module/gmall-offline-warehouse}"
export HADOOP_HOME="${HADOOP_HOME:-/opt/module/hadoop-3.3.4}"
export HIVE_HOME="${HIVE_HOME:-/opt/module/hive}"
export DATAX_HOME="${DATAX_HOME:-/opt/module/datax}"
export FLUME_HOME="${FLUME_HOME:-/opt/module/flume}"
export MAXWELL_HOME="${MAXWELL_HOME:-/opt/module/maxwell}"
export KAFKA_HOME="${KAFKA_HOME:-/opt/module/kafka}"
export JAVA_HOME="${JAVA_HOME:-/opt/module/jdk1.8.0_212}"

# ---------- 集群节点 ----------
export NODE_MASTER="${NODE_MASTER:-hadoop102}"
export NODE_SLAVE1="${NODE_SLAVE1:-hadoop103}"
export NODE_SLAVE2="${NODE_SLAVE2:-hadoop104}"
export NODES="${NODES:-${NODE_MASTER} ${NODE_SLAVE1} ${NODE_SLAVE2}}"

# ---------- MySQL（业务库 + Hive Metastore） ----------
export MYSQL_HOST="${MYSQL_HOST:-${NODE_MASTER}}"
export MYSQL_PORT="${MYSQL_PORT:-3306}"
export MYSQL_USER="${MYSQL_USER:-root}"
export MYSQL_PASSWORD="${MYSQL_PASSWORD:-CHANGE_ME}"
export MYSQL_DB="${MYSQL_DB:-gmall}"
export HIVE_METASTORE_DB="${HIVE_METASTORE_DB:-metastore}"

# ---------- Kafka ----------
export KAFKA_BOOTSTRAP="${KAFKA_BOOTSTRAP:-${NODE_MASTER}:9092,${NODE_SLAVE1}:9092,${NODE_SLAVE2}:9092}"
export TOPIC_LOG="${TOPIC_LOG:-topic_log}"
export TOPIC_DB="${TOPIC_DB:-topic_db}"

# ---------- HDFS ----------
export HDFS_DEFAULT_FS="${HDFS_DEFAULT_FS:-hdfs://${NODE_MASTER}:8020}"
export HDFS_ORIGIN_ROOT="${HDFS_ORIGIN_ROOT:-/origin_data/gmall}"
export HDFS_WAREHOUSE_DIR="${HDFS_WAREHOUSE_DIR:-/user/hive/warehouse}"

# ---------- Hive ----------
export HIVE_DB="${HIVE_DB:-gmall}"
export HIVE_CONF_DIR="${HIVE_CONF_DIR:-${HIVE_HOME}/conf}"

# ---------- 跑批行为 ----------
# 是否合并小文件（1 开启）
export MERGE_SMALL_FILES="${MERGE_SMALL_FILES:-1}"
# 数据质量校验失败是否中断（1 中断）
export DQ_FAIL_FAST="${DQ_FAIL_FAST:-1}"
# 单日跑批最大重试次数
export MAX_RETRY="${MAX_RETRY:-2}"

# ---------- 加载本地覆盖 ----------
_ENV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "${_ENV_DIR}/env.local.sh" ]]; then
  # shellcheck disable=SC1091
  source "${_ENV_DIR}/env.local.sh"
fi

# ---------- 公共函数 ----------
log()  { echo "[$(date '+%F %T')] $*"; }
warn() { echo "[$(date '+%F %T')] [WARN] $*" >&2; }
die()  { echo "[$(date '+%F %T')] [ERROR] $*" >&2; exit 1; }

# 解析业务日期：显式传入 > 默认 T-1
resolve_do_date() {
  if [[ -n "${1:-}" ]]; then
    echo "$1"
  else
    date -d "-1 day" +%F
  fi
}

# 校验日期格式
assert_date() {
  [[ "${1:-}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || die "非法日期：${1:-<empty>}，应为 yyyy-MM-dd"
}

# 确保 HDFS 目录存在且为空（幂等重跑）
ensure_hdfs_dir() {
  local path="$1"
  if "${HADOOP_HOME}/bin/hadoop" fs -test -e "${path}" >/dev/null 2>&1; then
    log "清理已有 HDFS 路径：${path}"
    "${HADOOP_HOME}/bin/hadoop" fs -rm -r -f "${path}" >/dev/null
  fi
  "${HADOOP_HOME}/bin/hadoop" fs -mkdir -p "${path}"
}

# 执行单个 Hive SQL 文件，注入 do_date
run_hive_sql() {
  local sql_file="$1" do_date="$2"
  [[ -f "${sql_file}" ]] || die "SQL 文件不存在：${sql_file}"
  log "执行 Hive SQL：${sql_file}  do_date=${do_date}"
  "${HIVE_HOME}/bin/hive" \
    --hiveconf warehouse_dir="${HDFS_WAREHOUSE_DIR}" \
    --hiveconf hive.exec.dynamic.partition=true \
    --hiveconf hive.exec.dynamic.partition.mode=nonstrict \
    --hiveconf hive.exec.max.dynamic.partitions=10000 \
    --hivevar db="${HIVE_DB}" \
    --hivevar do_date="${do_date}" \
    --hivevar origin_root="${HDFS_ORIGIN_ROOT}" \
    -f "${sql_file}"
}

# 断言依赖命令存在
require_cmd() {
  for c in "$@"; do
    command -v "${c}" >/dev/null 2>&1 || die "缺少命令：${c}"
  done
}
