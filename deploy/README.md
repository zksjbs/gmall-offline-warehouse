# 部署模板

| 文件 | 用途 | 渲染后目标 |
|------|------|-----------|
| `hive-site.xml` | Hive Metastore 指向 MySQL、开启动态分区 | `$HIVE_HOME/conf/hive-site.xml` |
| `../maxwell/config.properties` | Maxwell binlog 采集 | `$MAXWELL_HOME/config.properties` |
| `../flume/*.conf` | Flume 三组链路 | `$FLUME_HOME/job/` |

所有模板中的 `${VAR}` 来自 `scripts/utils/env.sh`，用统一渲染脚本生成实际配置：

```bash
scripts/utils/render_conf.sh deploy/hive-site.xml > $HIVE_HOME/conf/hive-site.xml
scripts/utils/render_conf.sh maxwell/config.properties > $MAXWELL_HOME/config.properties
```

> 渲染产物含真实口令，只落在本机，禁止提交到 Git。`.gitignore` 已排除 `env.local.sh`、
> `*.local.properties` 等本地文件。

## 初始化 Metastore

```bash
mysql -uroot -p -e "CREATE DATABASE metastore DEFAULT CHARACTER SET utf8;"
schematool -initSchema -dbType mysql -verbose
# 中文注释支持，见 docs/08-faq.md Q3
```
