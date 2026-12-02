# 贡献指南

欢迎提交 Issue / PR。为保持仓库一致性，请遵循以下约定。

## 提交前检查清单

- [ ] SQL 文件放在正确的 `sql/<编号>-<层>/` 目录，文件名符合 [分层规范](docs/03-layering-spec.md)
- [ ] SQL 头部注释块完整（表名、口径、输入、输出、日期）
- [ ] 使用 `INSERT OVERWRITE ... PARTITION (dt='${do_date}')`，未硬编码日期
- [ ] 没有 `SELECT *`（ODS JSON 解析除外）、没有明文密码/主机名
- [ ] 新增或变更指标已同步更新 `docs/07-metrics-and-bi.md`
- [ ] 新增表已同步更新 `docs/05-data-dictionary.md`
- [ ] 本地执行 `scripts/quality/check.sh <do_date>` 通过
- [ ] 更新 `CHANGELOG.md`

## Commit 规范

```
<type>(<scope>): <简述>

type: feat | fix | docs | refactor | perf | chore
scope: ods | dwd | dim | dws | dwt | ads | sync | flume | scripts | ci
```

示例：

```
feat(ads): 增加近30天品类复购率指标
fix(dim): 修复用户拉链表 end_date 未闭合的问题
docs(readme): 补充单机体验说明
```

## 分支与流程

1. Fork / 新建分支 `feature/xxx` 或 `fix/xxx`。
2. 提交 PR 到 `main`，描述变更内容与验证方式。
3. CI（`.github/workflows/sql-check.yml`）通过后由维护者合并。

## 安全

- **禁止**提交任何真实凭证、内网地址、业务数据样本。
- 配置文件统一使用 `CHANGE_ME` 占位符，真实值放本地 `env.local.sh`。
- 若发现仓库中意外出现敏感信息，请直接联系维护者，不要公开扩散。

## 内容边界

本仓库不包含原始教学资料（Word/PDF）与任何受版权保护的原文转载；所有文档均为独立整理与重写。贡献时请勿粘贴大段第三方原文。
