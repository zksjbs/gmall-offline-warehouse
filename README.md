# Gmall 电商离线数据仓库

> 一套可直接阅读、可按日重跑、可接调度的电商离线数仓实现：从埋点日志与 MySQL 业务数据采集，到 **ODS / DWD / DIM / DWS / DWT / ADS** 分层建模，再到指标输出与 BI 报表。

![License](https://img.shields.io/badge/license-MIT-blue)
![Hive](https://img.shields.io/badge/Hive-3.1.3-orange)
![Hadoop](https://img.shields.io/badge/Hadoop-3.3.x-green)
![SQL](https://img.shields.io/badge/SQL-34%20scripts-brightgreen)
![Docs](https://img.shields.io/badge/docs-%E4%B8%AD%E6%96%87-blueviolet)

---

## 一、这个项目解决什么问题

电商业务系统里有 36 张业务表（订单、支付、退款、优惠券、商品、用户……）和每天持续产生的用户行为埋点日志。业务库适合 OLTP，却不适合做「近 30 天各品类 GMV」「用户留存率」「复购率」这类跨天、跨表、大扫描的分析查询。

本项目把这些原始数据按天同步到 HDFS，用 Hive 构建分层数据模型，最终产出稳定的 ADS 指标表供 Superset / 报表系统直接查询。

**典型产出指标**：GMV、订单数、支付人数、客单价、UV/PV、跳出率、页面路径、各品牌/品类销售排行、省份分布、新增用户、留存率、复购率、沉默用户、回流用户等。

---

## 二、相比原始教学资料做了哪些「优化完善」

原始资料是一套按顺序操作的实验手册，本仓库把它重构成一个**工程化可维护**的项目：

| # | 优化点 | 说明 |
|---|--------|------|
| 1 | **配置与代码分离** | 所有 hostname、端口、账号密码、HDFS 路径抽到 `scripts/utils/env.sh`，脚本与 SQL 不再硬编码 `hadoop102` / `000000` |
| 2 | **幂等可重跑** | 统一 `do_date` 参数；同步前清理目标分区/路径，Hive 统一 `INSERT OVERWRITE`，任一天可安全重跑 |
| 3 | **SQL 分层拆分** | 34 个 SQL 按层、按主题拆成独立文件，每个文件自带注释、分区说明与依赖关系，可单独执行 |
| 4 | **统一执行入口** | `scripts/hive/run_sql.sh` 通用执行器 + `daily_load.sh` 全流程编排，支持按层、按日、按单文件执行 |
| 5 | **数据质量校验** | 新增行数/主键唯一性/金额勾稽校验脚本与校验 SQL，失败即中断并告警 |
| 6 | **完整中文文档体系** | 架构、环境、分层规范、同步策略、数据字典、调度运维、指标口径、FAQ 八份文档 |
| 7 | **指标口径显式化** | 每个 ADS 指标都写明业务口径、统计周期、维度与数据来源，避免「同名不同义」 |
| 8 | **ADS 幂等化** | 把原教程「读自身再 UNION」的非分区累积表改为按日分区 + `INSERT OVERWRITE`，消除 Hive 自读自写报错并支持重跑 |
| 9 | **安全与协作** | 不提交任何密钥与原始 Word 资料；提供 CI 静态检查、贡献指南 |

---

## 三、整体架构

```mermaid
flowchart TB
    subgraph SRC["数据源层"]
        L["前端埋点日志<br/>page / event / start / display"]
        M["MySQL 业务库 gmall<br/>36 张业务表"]
    end

    subgraph COLLECT["采集层"]
        F1["Flume<br/>file → Kafka"]
        MX["Maxwell<br/>binlog → Kafka<br/>增量表"]
        DX["DataX<br/>MySQL → HDFS<br/>全量表"]
    end

    subgraph MQ["消息与存储"]
        K1["Kafka<br/>topic_log"]
        K2["Kafka<br/>topic_db"]
        HDFS["HDFS<br/>/origin_data/gmall"]
    end

    subgraph WAREHOUSE["Hive 数仓（六层）"]
        ODS["ODS 原始数据层<br/>日志表 + 30 张业务表"]
        DWD["DWD 明细数据层<br/>事务型事实表"]
        DIM["DIM 维度层<br/>商品/用户/地区/活动/优惠券"]
        DWS["DWS 轻度汇总层<br/>1d / nd 粒度"]
        DWT["DWT 主题累计层<br/>历史至今累计"]
        ADS["ADS 应用数据层<br/>指标结果表"]
    end

    subgraph APP["应用与调度"]
        SCHED["Azkaban / DolphinScheduler<br/>按日调度 DAG"]
        BI["Superset / ECharts<br/>可视化报表"]
        DQ["数据质量校验"]
    end

    L --> F1 --> K1
    M --> MX --> K2
    M --> DX --> HDFS
    K1 --> F2["Flume Kafka→HDFS"] --> HDFS
    K2 --> F3["Flume Kafka→HDFS"] --> HDFS
    HDFS --> ODS --> DWD --> DWS --> DWT --> ADS
    DIM -.维度关联.-> DWD
    DIM -.维度关联.-> DWS
    SCHED -.驱动.-> WAREHOUSE
    DQ -.校验.-> WAREHOUSE
    ADS --> BI
```

> 架构图源文件：[assets/architecture.mmd](assets/architecture.mmd)

---

## 四、数据分层

| 层 | 全称 | 职责 | 命名规范 | 典型表 |
|----|------|------|----------|--------|
| ODS | Operational Data Store | 原始数据落地，保持源系统原貌，按天分区 | `ods_{表名}_full` / `ods_{表名}_inc` / `ods_log_inc` | `ods_order_info_inc` |
| DWD | Data Warehouse Detail | 清洗、脱敏、维度退化，构建最细粒度事实 | `dwd_{数据域}_{业务过程}_inc` | `dwd_trade_order_detail_inc` |
| DIM | Dimension | 维度一致性，含拉链表处理缓慢变化维 | `dim_{维度}_full` / `dim_{维度}_zip` | `dim_user_zip` |
| DWS | Data Warehouse Summary | 按主题/粒度做轻度聚合（1日/N日） | `dws_{数据域}_{粒度}_{过程}_{周期}` | `dws_trade_user_order_1d` |
| DWT | Data Warehouse Topic | 主题累计（历史至今），避免反复扫描历史 | `dwt_{主题}_topic` | `dwt_user_topic` |
| ADS | Application Data Service | 面向报表的应用指标，直接供 BI 查询 | `ads_{报表/指标}` | `ads_traffic_stats_by_channel` |

**数据域划分**：交易域、流量域、用户域、互动域、营销域、工具域。

> **关于 DWT**：主流五层建模把「历史至今累计」放在 DWS 的 `*_td` 表中。本仓库额外提供可选的 DWT 主题累计层（`dwt_user_topic` / `dwt_sku_topic` / `dwt_visitor_topic`）用于收敛跨主题宽表；当前 ADS 仍直接基于 DWS，可按需切换。

---

## 五、技术栈

| 组件 | 版本 | 用途 |
|------|------|------|
| Hadoop (HDFS / YARN) | 3.3.x | 分布式存储与资源调度 |
| Hive | 3.1.3 | 数仓 SQL 引擎（Metastore 存 MySQL） |
| MySQL | 8.0.x | 业务库 `gmall` + Hive Metastore |
| ZooKeeper | 3.7.x | Kafka / 集群协调 |
| Kafka | 3.x | 日志与 binlog 消息缓冲（`topic_log` / `topic_db`） |
| Flume | 1.10.1 | 日志采集与 Kafka→HDFS 落盘 |
| Maxwell | 1.4x | MySQL binlog 增量采集（含首日 bootstrap） |
| DataX | 3.0 | 全量表 MySQL→HDFS 离线同步 |
| Azkaban / DolphinScheduler | — | 按日任务调度 |
| Superset / ECharts | — | 可视化报表 |
| Java | 8 | Flume 自定义拦截器 |

集群规划（3 节点）：`hadoop102`（主）、`hadoop103`、`hadoop104`（Flume 消费、Hive 客户端）。

---

## 六、目录结构

```
gmall-offline-warehouse/
├── README.md                    # 本文件
├── LICENSE / CHANGELOG.md / CONTRIBUTING.md
├── docs/                        # 中文文档体系（8 篇）
│   ├── 01-architecture.md       # 架构与数据流
│   ├── 02-environment.md        # 环境准备与组件部署
│   ├── 03-layering-spec.md      # 分层与命名规范
│   ├── 04-data-sync.md          # 全量/增量同步策略
│   ├── 05-data-dictionary.md    # 36 张业务表字段字典
│   ├── 06-scheduling.md         # 调度 DAG、启停、数据质量
│   ├── 07-metrics-and-bi.md     # ADS 指标口径与报表
│   └── 08-faq.md                # 常见问题
├── sql/                         # 分层 SQL（按编号顺序执行）
│   ├── 00-init/                 # 建库与初始化
│   ├── 01-ods/                  # ODS 建表与装载
│   ├── 02-dwd/                  # DWD 事实表
│   ├── 03-dim/                  # DIM 维度表（含拉链表）
│   ├── 04-dws/                  # DWS 轻度汇总
│   ├── 05-dwt/                  # DWT 累计主题
│   ├── 06-ads/                  # ADS 应用指标
│   └── 99-quality/              # 数据质量校验 SQL
├── scripts/
│   ├── utils/env.sh             # 全局配置（唯一需要修改的地方）
│   ├── cluster/                 # 集群启停脚本
│   ├── sync/                    # 数据同步脚本
│   ├── hive/                    # SQL 执行器与每日编排
│   └── quality/                 # 数据质量校验
├── flume/                       # Flume 配置 + 自定义拦截器 Java 源码
├── datax/                       # DataX 作业示例与配置生成器说明
├── maxwell/config.properties    # Maxwell 配置模板
├── deploy/                      # hive-site.xml 等部署模板
├── assets/architecture.mmd      # 架构图源文件
└── .github/workflows/           # CI：SQL 与文档静态检查
```

---

## 七、快速开始

### 7.1 前置条件

- 3 节点 Linux 集群，已部署 Hadoop / Hive / ZooKeeper / Kafka / Flume / DataX / Maxwell / MySQL
- 业务库 `gmall` 已建好并灌入模拟数据
- 各节点已配置 SSH 免密与 `~/bin` 加入 PATH
- 本地已安装 JDK 8 + Maven（仅需编译 Flume 拦截器时）

### 7.2 配置

```bash
git clone https://github.com/zkjsbjs/gmall-offline-warehouse.git
cd gmall-offline-warehouse
cp scripts/utils/env.sh scripts/utils/env.local.sh   # 本地配置不入 Git
vi scripts/utils/env.local.sh                        # 填主机、路径、账号
```

> ⚠️ 仓库内所有密码均为占位符 `CHANGE_ME`，请勿把真实凭据提交到 Git。

### 7.3 执行顺序

```bash
# 1) 启动集群与采集通道
scripts/cluster/cluster.sh start

# 2) 首日：增量表 bootstrap 全量初始化（仅首次执行）
scripts/sync/mysql_to_kafka_inc_init.sh all

# 3) 每日：全量表同步 + 数据落 ODS
scripts/sync/mysql_to_hdfs_full.sh all 2022-06-08
scripts/hive/hdfs_to_ods.sh 2022-06-08

# 4) 编译并部署 Flume 拦截器（一次性）
cd flume/interceptor && mvn package -DskipTests

# 5) 按日跑全链路建模（可指定层）
scripts/hive/daily_load.sh 2022-06-08            # 全链路
scripts/hive/run_sql.sh 06-ads ads_trade.sql 2022-06-08          # 单文件重跑

# 6) 数据质量校验
scripts/quality/check.sh 2022-06-08
```

详细步骤见 [docs/02-environment.md](docs/02-environment.md) 与 [docs/06-scheduling.md](docs/06-scheduling.md)。

---

## 八、指标体系（ADS 层）

| 主题 | 指标/报表 | 口径摘要 | SQL 文件 |
|------|-----------|----------|---------|
| 流量 | 各渠道流量统计 | UV / PV / 会话数 / 平均停留 / 跳出率（1/7/30 日） | `ads_traffic.sql` |
| 流量 | 页面路径分析 | 页面跳转桑基图数据 | `ads_traffic.sql` |
| 用户 | 用户变动统计 | 新增 / 回流 / 沉默 / 流失 | `ads_user.sql` |
| 用户 | 用户留存率 | 新增用户 1/2/3/7/14 日留存 | `ads_user.sql` |
| 用户 | 用户新增活跃统计 | 新增 / 活跃用户数 | `ads_user.sql` |
| 用户 | 用户行为漏斗 | 首页→详情→加购→下单→支付转化 | `ads_user.sql` |
| 用户 | 新增下单 / 连续下单用户 | 首单用户数、近 7 日连续 3 日下单人数 | `ads_user.sql` |
| 商品 | 各品牌复购率 | 近 30 日品牌复购人数占比 | `ads_sku.sql` |
| 商品 | 品牌 / 品类下单统计 | 下单次数、件数、金额 | `ads_sku.sql` |
| 商品 | 购物车 / 收藏 Top3 | 各品类购物车 Top3、各品牌收藏 Top3 | `ads_sku.sql` |
| 交易 | 下单到支付间隔 | 支付成功订单平均时长 | `ads_trade.sql` |
| 交易 | 各省份交易统计 | 订单数、下单 / 支付金额 | `ads_trade.sql` |
| 营销 | 优惠券使用统计 | 领用数、使用数、使用率、优惠金额 | `ads_trade.sql` |

完整业务口径与维度说明见 [docs/07-metrics-and-bi.md](docs/07-metrics-and-bi.md)。

---

## 九、数据质量

每次跑批后执行 `scripts/quality/check.sh <do_date>`，覆盖：

- 各层分区行数非 0 且与上游量级一致
- 事实表主键/业务键唯一性
- 金额勾稽：`订单原始金额 = 实付 + 活动减免 + 优惠券减免 + 运费减免`
- 维度关联完整率（未匹配维度占比 < 阈值）
- 日期分区连续性与重复分区检测

---

## 十、Roadmap

- [x] 六层建模 SQL、采集/同步脚本、中文文档体系
- [x] 幂等重跑、配置分离、数据质量校验
- [ ] 提供 `docker-compose` 单机演示环境（无需 3 节点集群即可体验）
- [ ] 补充 DolphinScheduler 完整 DAG 定义 JSON
- [ ] 增加 Superset 仪表盘导入模板
- [ ] 增加 Hive → StarRocks/Doris 的 ADS 加速导出

---

## 十一、版权与致谢

- 本仓库的 **SQL、脚本、文档均为独立整理与重构实现**，用于学习与工程实践交流。
- 业务模型与教学思路参考自公开的尚硅谷《大数据项目之电商数仓 V6.0》系列教程，**原始 Word/PDF 教学资料未包含在本仓库中，也不随本仓库分发**，其版权归原作者所有。
- 若你是原作者或权利人，认为内容需要调整，欢迎提 Issue 联系，我会及时处理。
- 本仓库不含任何真实业务数据、账号或密钥；所有示例凭据均为占位符。

---

## 十二、贡献与许可

欢迎提 Issue / PR，见 [CONTRIBUTING.md](CONTRIBUTING.md)。采用 [MIT License](LICENSE)。
