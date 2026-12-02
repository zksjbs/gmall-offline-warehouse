# Changelog

所有 notable changes 会记录在这里，格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [1.0.0] - 2026-12-02

### Added

- 初始化仓库：六层（ODS/DWD/DIM/DWS/DWT/ADS，其中 DWT 为可选增强层）完整建模 SQL。
- 采集链路配置：Flume 三组 conf + 两个自定义拦截器 Java 源码与 Maven 工程。
- 同步链路：DataX 全量作业示例、Maxwell 配置模板、全量/首日初始化脚本。
- 统一执行入口：`run_sql.sh` / `hdfs_to_ods.sh` / `daily_load.sh`，支持按日幂等重跑。
- 配置分离：`scripts/utils/env.sh` 集中管理主机、路径、账号，示例密码统一 `CHANGE_ME`。
- 数据质量：行数、主键唯一、金额勾稽、维度关联完整率校验。
- 中文文档体系 8 篇：架构、环境、规范、同步、数据字典、调度、指标、FAQ。
- CI：SQL 编码/关键字/日期硬编码与 Markdown 链接静态检查。

### Changed

- 相比原始教程：去除硬编码主机与密码、所有脚本支持 `do_date`、统一 `INSERT OVERWRITE`、
  SQL 按层拆分、ADS 改为按日分区幂等覆盖（消除自引用 UNION）、零拷贝挂载 ODS 分区、补充指标口径与数据质量校验。

### Notes

- 原始 Word 教学资料不随仓库分发，详见 README「版权与致谢」。
