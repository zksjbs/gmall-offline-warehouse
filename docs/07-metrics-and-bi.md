# 07 指标口径与 BI 报表

> **口径优先**：任何指标在改动 SQL 前，必须先在本文档确认业务口径。
> 所有 ADS 表按 `dt` 分区，同一指标不同日期互不影响；SQL 见 `sql/06-ads/` 下 4 个主题文件。

## 7.1 流量主题（`ads_traffic.sql`）

| 表 | 指标 | 业务口径 | 维度 | 周期 | 主要来源 |
|----|------|----------|------|------|----------|
| `ads_traffic_stats_by_channel` | 各渠道流量统计 | 按渠道统计访客数、会话数、页面浏览数、平均停留时长、跳出率 | 渠道 `channel` | 1/7/30 日 | `dws_traffic_session_page_view_1d` |
| `ads_page_path` | 页面路径分析 | 统计每个页面的上一页来源及其跳转次数，用于桑基图 | 当前页 / 来源页 | 当日 | `dwd_traffic_page_view_inc` |

- **UV**：`mid_id` 去重；**PV**：页面浏览事件计数；**会话**：`session_id` 去重。
- **跳出率**：只浏览一个页面即离开的会话数 / 总会话数。

## 7.2 用户主题（`ads_user.sql`）

| 表 | 指标 | 业务口径 | 维度 | 周期 |
|----|------|----------|------|------|
| `ads_user_change` | 用户变动统计 | 当日新增、回流、沉默、流失用户数 | 日期 | 当日 |
| `ads_user_retention` | 用户留存率 | 新增用户在第 1/2/3/7/14 日仍活跃的比例 | 留存天数 | 当日回溯 |
| `ads_user_stats` | 用户新增活跃统计 | 新增用户数、活跃用户数（1/7/30 日窗口） | 日期 | 1/7/30 日 |
| `ads_user_action` | 用户行为漏斗 | 首页 → 商品详情 → 加购 → 下单 → 支付各步人数与转化率 | 日期 | 当日 |
| `ads_new_order_user_stats` | 新增下单用户统计 | 当日首次下单用户数及其贡献订单金额 | 日期 | 当日 |
| `ads_order_continuously_user_count` | 连续下单用户数 | 最近 7 日内连续 3 日均有下单的用户数 | 日期 | 近 7 日 |

- **新增用户**：`login_date_first = 当日`；**活跃用户**：当日有登录或页面浏览。
- **留存率分母**：当日新增用户数；分子：该批用户在第 N 日仍活跃的数量。

## 7.3 商品主题（`ads_sku.sql`）

| 表 | 指标 | 业务口径 | 维度 | 周期 |
|----|------|----------|------|------|
| `ads_repeat_purchase_by_tm` | 各品牌复购率 | 近 30 日购买同一品牌 ≥2 次的用户 / 该品牌总购买用户 | 品牌 `tm_id` | 近 30 日 |
| `ads_order_stats_by_tm` | 各品牌下单统计 | 下单次数、件数、金额 | 品牌 | 1/7/30 日 |
| `ads_order_stats_by_cate` | 各品类下单统计 | 下单次数、件数、金额 | 一级/二级/三级品类 | 1/7/30 日 |
| `ads_sku_cart_num_top3_by_cate` | 品类购物车 Top3 | 各三级品类中购物车存量最高的 3 个 SKU | 三级品类 | 当日快照 |
| `ads_sku_favor_count_top3_by_tm` | 品牌收藏 Top3 | 各品牌中被收藏次数最多的 3 个 SKU | 品牌 | 当日 |

- **金额口径**：统一使用 `split_total_amount`（最终分摊金额，已扣活动与优惠券减免），不含运费。

## 7.4 交易与优惠券主题（`ads_trade.sql`）

| 表 | 指标 | 业务口径 | 维度 | 周期 |
|----|------|----------|------|------|
| `ads_order_to_pay_interval_avg` | 下单到支付平均间隔 | 支付成功订单的 `callback_time − create_time` 平均值（分钟） | 日期 | 当日 |
| `ads_order_by_province` | 各省份交易统计 | 订单数、下单金额、支付金额 | 省份 `province_id` | 1/7/30 日 |
| `ads_coupon_stats` | 优惠券使用统计 | 领用数、使用数、使用率、优惠金额 | 优惠券 `coupon_id` | 当日 |

## 7.5 可选增强：DWT 主题宽表

`sql/05-dwt/` 提供 3 张累计主题宽表，供临时分析与后续指标下沉，**当前 ADS 仍直接基于 DWS**：

| 表 | 内容 |
|----|------|
| `dwt_user_topic` | 用户历史至今下单/登录累计、近 30 日支付金额与支付天数 |
| `dwt_sku_topic` | 商品历史至今销量/销售额、近 7/30 日销量、累计购买用户数 |
| `dwt_visitor_topic` | 访客历史至今访问天数/PV/停留时长/会话数、近 30 日活跃 |

## 7.6 报表数据导出

ADS 表在 Hive 中，Superset 直连 Hive 较慢时，可用 DataX 每日把 ADS 结果导出到 MySQL 报表库 `gmall_report`：

```bash
python $DATAX_HOME/bin/datax.py \
  -p"-Ddo_date=${do_date} -Dmysql_host=${MYSQL_HOST} -Dmysql_password=${MYSQL_PASSWORD}" \
  $DATAX_HOME/job/export/gmall.ads_*.json
```

- 目标表按 `dt` 覆盖写入（`writeMode: truncate` + 先删当日数据），保证可重跑。
- 导出节点放在 `quality/check.sh` **之后**，校验失败不导出脏数据。
- MySQL 侧建表语句需与 ADS 字段顺序、类型一致。

## 7.7 Superset 看板建议

| 看板 | 数据源 | 图表 |
|------|--------|------|
| 交易总览 | `ads_order_by_province` / `ads_order_stats_by_tm` | 指标卡（GMV、订单数）、省份地图、品牌排行条形图、趋势折线 |
| 用户分析 | `ads_user_stats` / `ads_user_retention` / `ads_user_action` | 新增活跃趋势、留存热力图、漏斗图 |
| 流量分析 | `ads_traffic_stats_by_channel` / `ads_page_path` | 渠道对比柱图、页面路径桑基图 |
| 商品分析 | `ads_repeat_purchase_by_tm` / `ads_sku_cart_num_top3_by_cate` | 复购率排行、Top3 表格 |

连接 Hive 时用 HiveServer2（`hive.server2.thrift.port=10000`），或连接导出后的 MySQL 报表库以获得更好响应速度。

## 7.8 口径管理约定

1. **单一事实来源**：指标口径以本文档为准；SQL 与文档不一致时视为 bug。
2. **变更流程**：改口径 → 更新本文档 → 改 SQL → 更新 `CHANGELOG.md` → 通知看板使用方。
3. **命名一致**：ADS 字段名与 DWS/DWD 中的度量名保持可追溯（如 `order_total_amount`）。
4. **时间口径**：所有指标按 `dt`（业务日期，T-1）统计；「近 N 日」含当日，即 `[dt-N+1, dt]`。
5. **金额单位**：人民币元，`decimal(16,2)`；比率统一为百分数（0–100），字段名以 `_rate` 结尾。
