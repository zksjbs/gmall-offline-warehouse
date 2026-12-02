# DataX 配置生成器说明

原教程使用一个 Java 生成器（`datax-config-generator`）读取 MySQL 元数据，为每张表生成
`gmall.{table}.json`。本仓库保留该思路，但做了两点调整：

1. 生成的 json 中所有主机/账号/密码改为 `${...}` 占位符，由同步脚本运行时注入；
2. 生成器输出统一放到 `$DATAX_HOME/job/import/`，与 `mysql_to_hdfs_full.sh` 中的路径一致。

## 使用步骤

```bash
cp configuration.properties configuration.local.properties   # 填真实值，不入库
java -jar datax-config-generator-1.0-SNAPSHOT-jar-with-dependencies.jar
ls /opt/module/datax/job/import/gmall.*.json | wc -l        # 应为 17
```

生成器不在本仓库内（避免引入二进制 jar），可自行按表结构生成或复用原教程提供的工具。
