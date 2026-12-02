# DataX 作业配置

本目录存放 17 张全量表的 DataX json 作业。仓库仅提供 `gmall.activity_info.json` 作为模板，
其余 16 张表由配置生成器按 MySQL 表结构自动生成（见 `../gen_config/`）。

## 参数化说明

模板中的占位符由 `scripts/sync/mysql_to_hdfs_full.sh` 通过 `datax.py -p"-Dk=v"` 注入，
**不再把主机、库名、密码写死在 json 里**：

| 占位符 | 来源 |
|--------|------|
| `${mysql_host}` `${mysql_port}` `${mysql_database}` | `env.sh` |
| `${mysql_username}` `${mysql_password}` | `env.sh`（本地 `env.local.sh` 覆盖） |
| `${hdfs_default_fs}` | `env.sh` |
| `${targetdir}` | 脚本按 `${HDFS_ORIGIN_ROOT}/db/{table}_full/{do_date}` 动态生成 |

## 手工测试

```bash
hadoop fs -mkdir -p /origin_data/gmall/db/activity_info_full/2022-06-08
python $DATAX_HOME/bin/datax.py \
  -p"-Dtargetdir=/origin_data/gmall/db/activity_info_full/2022-06-08 \
     -Dmysql_host=CHANGE_ME_HOST -Dmysql_port=3306 -Dmysql_username=root \
     -Dmysql_password=CHANGE_ME -Dmysql_database=gmall \
     -Dhdfs_default_fs=hdfs://CHANGE_ME_HOST:8020" \
  $GMALL_HOME/datax/job/gmall.activity_info.json
```
