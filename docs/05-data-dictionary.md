# 05 数据字典

> 本字典覆盖 MySQL 业务库 `gmall` 的 36 张表及其字段说明，并标注每张表在数仓中的同步策略。
> 字段说明来自业务表结构整理，字段类型以 ODS 建表 SQL 为准（见 `sql/01-ods/`）。

## 图例与统计

| 标记 | 含义 | 同步工具 | ODS 表名 |
|------|------|----------|----------|
| **全量** | 每日全量快照，适合小表/维度表 | DataX | `ods_{表}_full` |
| **增量** | 每日新增及变更，首日需 bootstrap | Maxwell + Flume | `ods_{表}_inc` |
| 未同步 | 业务库内部使用，本数仓不采集 | — | — |

| 统计项 | 数量 |
|--------|------|
| 业务表总数 | 36 |
| 进入数仓的全量表 | 17 |
| 进入数仓的增量表 | 13 |
| ODS 业务表合计 | 30 |
| 另有 ODS 日志表 | 1（`ods_log_inc`） |

> 注：`cart_info` 同时存在全量与增量两份 ODS 表，分别用于「购物车周期快照」和「加购事务事实」。

## 同步策略速查

| 表名 | 中文名 | 策略 | ODS 表 |
|------|--------|------|--------|

| `activity_info` | 活动信息表 | **全量** | `ods_activity_info_full` |
| `activity_rule` | 活动规则表 | **全量** | `ods_activity_rule_full` |
| `activity_sku` | 活动商品关联表 | 未同步 | `—` |
| `base_attr_info` | 平台属性表 | 未同步 | `—` |
| `base_attr_value` | 平台属性值表 | 未同步 | `—` |
| `base_category1` | 一级分类表 | **全量** | `ods_base_category1_full` |
| `base_category2` | 二级分类表 | **全量** | `ods_base_category2_full` |
| `base_category3` | 三级分类表 | **全量** | `ods_base_category3_full` |
| `base_dic` | 字典表 | **全量** | `ods_base_dic_full` |
| `base_province` | 省份表 | **全量** | `ods_base_province_full` |
| `base_region` | 地区表 | **全量** | `ods_base_region_full` |
| `base_trademark` | 品牌表 | **全量** | `ods_base_trademark_full` |
| `cart_info` | 购物车表 | **全量** | `ods_cart_info_full` |
| `comment_info` | 评价表 | **增量** | `ods_comment_info_inc` |
| `coupon_info` | 优惠券信息表 | **全量** | `ods_coupon_info_full` |
| `coupon_range` | 优惠券优惠范围表 | 未同步 | `—` |
| `coupon_use` | 优惠券领用表 | **增量** | `ods_coupon_use_inc` |
| `favor_info` | 收藏表 | **增量** | `ods_favor_info_inc` |
| `order_detail` | 订单明细表 | **增量** | `ods_order_detail_inc` |
| `order_detail_activity` | 订单明细活动关联表 | **增量** | `ods_order_detail_activity_inc` |
| `order_detail_coupon` | 订单明细优惠券关联表 | **增量** | `ods_order_detail_coupon_inc` |
| `order_info` | 订单表 | **增量** | `ods_order_info_inc` |
| `order_refund_info` | 退单表 | **增量** | `ods_order_refund_info_inc` |
| `order_status_log` | 订单状态流水表 | **增量** | `ods_order_status_log_inc` |
| `payment_info` | 支付表 | **增量** | `ods_payment_info_inc` |
| `refund_payment` | 退款表 | **增量** | `ods_refund_payment_inc` |
| `sku_attr_value` | SKU平台属性表 | **全量** | `ods_sku_attr_value_full` |
| `sku_info` | SKU信息表 | **全量** | `ods_sku_info_full` |
| `sku_sale_attr_value` | SKU销售属性表 | **全量** | `ods_sku_sale_attr_value_full` |
| `spu_info` | SPU信息表 | **全量** | `ods_spu_info_full` |
| `spu_sale_attr` | SPU销售属性表 | 未同步 | `—` |
| `spu_sale_attr_value` | SPU销售属性值表 | 未同步 | `—` |
| `user_address` | 用户地址表 | 未同步 | `—` |
| `user_info` | 用户信息表 | **增量** | `ods_user_info_inc` |
| `promotion_pos` | 营销坑位表 | **全量** | `ods_promotion_pos_full` |
| `promotion_refer` | 营销渠道表 | **全量** | `ods_promotion_refer_full` |

---

## 活动与营销域

### 5.1 活动信息表（`activity_info`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_activity_info_full`

| 字段 | 说明 |
|------|------|
| `id` | 活动ID |
| `activity_name` | 活动名称 |
| `activity_type` | 活动类型（1：满减，2：折扣） |
| `activity_desc` | 活动描述 |
| `start_time` | 开始时间 |
| `end_time` | 结束时间 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.2 活动规则表（`activity_rule`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_activity_rule_full`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `activity_id` | 活动ID |
| `activity_type` | 活动类型 |
| `condition_amount` | 满减金额 |
| `condition_num` | 满减件数 |
| `benefit_amount` | 优惠金额 |
| `benefit_discount` | 优惠折扣 |
| `benefit_level` | 优惠级别 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.3 活动商品关联表（`activity_sku`）

> 同步策略：未同步 ｜ 通道：仅存在于业务库，本数仓不采集 ｜ ODS：`—`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `activity_id` | 活动ID |
| `sku_id` | SKU_ID |
| `create_time` | 创建时间 |

### 5.4 优惠券信息表（`coupon_info`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_coupon_info_full`

| 字段 | 说明 |
|------|------|
| `id` | 购物券编号 |
| `coupon_name` | 购物券名称 |
| `coupon_type` | 购物券类型 1 现金券 2 折扣券 3 满减券 4 满件打折券 |
| `condition_amount` | 满额数 |
| `condition_num` | 满件数 |
| `activity_id` | 活动编号 |
| `benefit_amount` | 减免金额 |
| `benefit_discount` | 折扣 |
| `create_time` | 创建时间 |
| `range_type` | 范围类型 1、商品(spuid) 2、品类(三级分类id) 3、品牌 |
| `limit_num` | 最多领用次数 |
| `taken_count` | 已领用次数 |
| `start_time` | 可以领取的开始时间 |
| `end_time` | 可以领取的结束时间 |
| `operate_time` | 修改时间 |
| `expire_time` | 过期时间 |
| `range_desc` | 范围描述 |

### 5.5 优惠券优惠范围表（`coupon_range`）

> 同步策略：未同步 ｜ 通道：仅存在于业务库，本数仓不采集 ｜ ODS：`—`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `coupon_id` | 优惠券ID |
| `range_type` | 范围类型 1、商品(spuid) 2、品类(三级分类id) 3、品牌 |
| `range_id` | 范围ID |

### 5.6 优惠券领用表（`coupon_use`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_coupon_use_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `coupon_id` | 购物券ID |
| `user_id` | 用户ID |
| `order_id` | 订单ID |
| `coupon_status` | 购物券状态（1：未使用 2：已使用） |
| `get_time` | 获取时间 |
| `using_time` | 使用时间 |
| `used_time` | 支付时间 |
| `expire_time` | 过期时间 |

### 5.7 营销坑位表（`promotion_pos`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_promotion_pos_full`

| 字段 | 说明 |
|------|------|
| `id` | 营销坑位ID |
| `pos_location` | 营销坑位位置 |
| `pos_type` | 营销坑位类型 |
| `promotion_type` | 营销类型 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.8 营销渠道表（`promotion_refer`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_promotion_refer_full`

| 字段 | 说明 |
|------|------|
| `id` | 营销渠道ID |
| `refer_name` | 营销渠道名称 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

## 商品与品类域

### 5.9 一级分类表（`base_category1`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_base_category1_full`

| 字段 | 说明 |
|------|------|
| `id` | 一级品类ID |
| `name` | 一级品类名称 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.10 二级分类表（`base_category2`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_base_category2_full`

| 字段 | 说明 |
|------|------|
| `id` | 二级品类ID |
| `name` | 二级品类名称 |
| `category1_id` | 一级品类ID |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.11 三级分类表（`base_category3`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_base_category3_full`

| 字段 | 说明 |
|------|------|
| `id` | 三级品类ID |
| `name` | 三级品类名称 |
| `category2_id` | 二级品类ID |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.12 品牌表（`base_trademark`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_base_trademark_full`

| 字段 | 说明 |
|------|------|
| `id` | 品牌ID |
| `tm_name` | 品牌名称 |
| `logo_url` | 品牌LOGO的图片路径 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.13 SKU信息表（`sku_info`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_sku_info_full`

| 字段 | 说明 |
|------|------|
| `id` | SKU_ID |
| `spu_id` | SPU_ID |
| `price` | 价格 |
| `sku_name` | SKU名称 |
| `sku_desc` | 商品规格描述 |
| `weight` | 重量 |
| `tm_id` | 品牌ID(冗余) |
| `category3_id` | 三级品类ID（冗余) |
| `sku_default_img` | 默认显示图片(冗余) |
| `is_sale` | 是否销售（1：是 0：否） |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.14 SKU平台属性表（`sku_attr_value`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_sku_attr_value_full`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `attr_id` | 属性ID（冗余) |
| `value_id` | 属性值ID |
| `sku_id` | SKU_ID |
| `attr_name` | 属性名称 |
| `value_name` | 属性值名称 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.15 SKU销售属性表（`sku_sale_attr_value`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_sku_sale_attr_value_full`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `sku_id` | SKU_ID |
| `spu_id` | SPU_ID（冗余） |
| `sale_attr_value_id` | 销售属性值ID |
| `sale_attr_id` | 销售属性ID |
| `sale_attr_name` | 销售属性名称 |
| `sale_attr_value_name` | 销售属性值名称 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.16 SPU信息表（`spu_info`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_spu_info_full`

| 字段 | 说明 |
|------|------|
| `id` | SPU_ID |
| `spu_name` | SPU名称 |
| `description` | 商品描述(后台简述） |
| `category3_id` | 三级品类ID |
| `tm_id` | 品牌ID |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.17 SPU销售属性表（`spu_sale_attr`）

> 同步策略：未同步 ｜ 通道：仅存在于业务库，本数仓不采集 ｜ ODS：`—`

| 字段 | 说明 |
|------|------|
| `id` | 编号（业务中无关联） |
| `spu_id` | SPU_ID |
| `base_sale_attr_id` | 销售属性ID |
| `sale_attr_name` | 销售属性名称（冗余） |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.18 SPU销售属性值表（`spu_sale_attr_value`）

> 同步策略：未同步 ｜ 通道：仅存在于业务库，本数仓不采集 ｜ ODS：`—`

| 字段 | 说明 |
|------|------|
| `id` | 销售属性值编号 |
| `spu_id` | SPU_ID |
| `base_sale_attr_id` | 销售属性ID |
| `sale_attr_value_name` | 销售属性值名称 |
| `sale_attr_name` | 销售属性名称（冗余） |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.19 平台属性表（`base_attr_info`）

> 同步策略：未同步 ｜ 通道：仅存在于业务库，本数仓不采集 ｜ ODS：`—`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `attr_name` | 属性名称 |
| `category_id` | 品类ID |
| `category_level` | 品类层级 |

### 5.20 平台属性值表（`base_attr_value`）

> 同步策略：未同步 ｜ 通道：仅存在于业务库，本数仓不采集 ｜ ODS：`—`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `value_name` | 属性值名称 |
| `attr_id` | 属性ID |

## 交易与订单域

### 5.21 购物车表（`cart_info`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_cart_info_full`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `user_id` | 用户ID |
| `sku_id` | SKU_ID |
| `cart_price` | 放入购物车时价格 |
| `sku_num` | 数量 |
| `img_url` | 图片连接 |
| `sku_name` | SKU名称 (冗余) |
| `is_checked` | 是否被选中 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |
| `is_ordered` | 是否已下单 |
| `order_time` | 下单时间 |
| `source_type` | 来源类型 |
| `source_id` | 来源编号 |

### 5.22 订单表（`order_info`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_order_info_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `consignee` | 收货人 |
| `consignee_tel` | 收件人电话 |
| `total_amount` | 总金额 |
| `order_status` | 订单状态 |
| `user_id` | 用户ID |
| `payment_way` | 付款方式 |
| `delivery_address` | 送货地址 |
| `order_comment` | 订单备注 |
| `out_trade_no` | 订单交易编号（第三方支付用) |
| `trade_body` | 订单描述(第三方支付用) |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |
| `expire_time` | 失效时间 |
| `process_status` | 进度状态 |
| `tracking_no` | 物流单编号 |
| `parent_order_id` | 父订单编号 |
| `img_url` | 图片路径 |
| `province_id` | 省份ID |
| `activity_reduce_amount` | 活动减免金额 |
| `coupon_reduce_amount` | 优惠券减免金额 |
| `original_total_amount` | 原价金额 |
| `feight_fee` | 运费金额 |
| `feight_fee_reduce` | 运费减免金额 |
| `refundable_time` | 可退款时间（签收后30天） |

### 5.23 订单明细表（`order_detail`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_order_detail_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `order_id` | 订单ID |
| `sku_id` | SKU_ID |
| `sku_name` | SKU名称（冗余) |
| `img_url` | 图片链接（冗余) |
| `order_price` | 购买价格(下单时sku价格） |
| `sku_num` | 购买个数 |
| `create_time` | 创建时间 |
| `source_type` | 来源类型 |
| `source_id` | 来源编号 |
| `split_total_amount` | 分摊总金额 |
| `split_activity_amount` | 分摊活动减免金额 |
| `split_coupon_amount` | 分摊优惠券减免金额 |
| `operate_time` | 修改时间 |

### 5.24 订单明细活动关联表（`order_detail_activity`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_order_detail_activity_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `order_id` | 订单ID |
| `order_detail_id` | 订单明细ID |
| `activity_id` | 活动ID |
| `activity_rule_id` | 活动规则ID |
| `sku_id` | SKU_ID |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.25 订单明细优惠券关联表（`order_detail_coupon`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_order_detail_coupon_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `order_id` | 订单ID |
| `order_detail_id` | 订单明细ID |
| `coupon_id` | 购物券ID |
| `coupon_use_id` | 购物券领用ID |
| `sku_id` | SKU_ID |
| `create_time` | 获取时间 |
| `operate_time` | 修改时间 |

### 5.26 订单状态流水表（`order_status_log`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_order_status_log_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `order_id` | 订单编号 |
| `order_status` | 订单状态 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.27 退单表（`order_refund_info`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_order_refund_info_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `user_id` | 用户ID |
| `order_id` | 订单ID |
| `sku_id` | SKU_ID |
| `refund_type` | 退款类型 |
| `refund_num` | 退货件数 |
| `refund_amount` | 退款金额 |
| `refund_reason_type` | 原因类型 |
| `refund_reason_txt` | 原因内容 |
| `refund_status` | 退款状态（0：待审批 1：已退款） |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.28 支付表（`payment_info`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_payment_info_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `out_trade_no` | 对外业务编号 |
| `order_id` | 订单编号 |
| `user_id` | 用户ID |
| `payment_type` | 支付类型（微信 支付宝） |
| `trade_no` | 交易编号 |
| `total_amount` | 支付金额 |
| `subject` | 交易内容 |
| `payment_status` | 支付状态 |
| `create_time` | 创建时间 |
| `callback_time` | 回调时间 |
| `callback_content` | 回调信息 |
| `operate_time` | 修改时间 |

### 5.29 退款表（`refund_payment`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_refund_payment_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `out_trade_no` | 对外业务编号 |
| `order_id` | 订单编号 |
| `sku_id` | SKU_ID |
| `payment_type` | 支付类型（微信 支付宝） |
| `trade_no` | 交易编号 |
| `total_amount` | 退款金额 |
| `subject` | 交易内容 |
| `refund_status` | 退款状态 |
| `create_time` | 创建时间 |
| `callback_time` | 回调时间 |
| `callback_content` | 回调信息 |
| `operate_time` | 修改时间 |

### 5.30 评价表（`comment_info`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_comment_info_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `user_id` | 用户ID |
| `nick_name` | 用户昵称 |
| `head_img` | 图片 |
| `sku_id` | 商品SKU_ID |
| `spu_id` | 商品SPU_ID |
| `order_id` | 订单ID |
| `appraise` | 评价 1 好评 2 中评 3 差评 |
| `comment_txt` | 评价内容 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

## 用户域

### 5.31 用户信息表（`user_info`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_user_info_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `login_name` | 用户名称 |
| `nick_name` | 用户昵称 |
| `passwd` | 用户密码 |
| `name` | 用户姓名 |
| `phone_num` | 手机号 |
| `email` | 邮箱 |
| `head_img` | 头像 |
| `user_level` | 用户级别 |
| `birthday` | 用户生日 |
| `gender` | 性别 M男,F女 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |
| `status` | 状态 |

### 5.32 用户地址表（`user_address`）

> 同步策略：未同步 ｜ 通道：仅存在于业务库，本数仓不采集 ｜ ODS：`—`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `user_id` | 用户ID |
| `province_id` | 省份ID |
| `user_address` | 用户地址 |
| `consignee` | 收件人 |
| `phone_num` | 联系方式 |
| `is_default` | 是否是默认 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.33 收藏表（`favor_info`）

> 同步策略：**增量** ｜ 通道：Maxwell + Flume ｜ ODS：`ods_favor_info_inc`

| 字段 | 说明 |
|------|------|
| `id` | 编号 |
| `user_id` | 用户ID |
| `sku_id` | SKU_ID |
| `spu_id` | SPU_ID |
| `is_cancel` | 是否已取消 0 正常 1 已取消 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

## 基础与地区域

### 5.34 字典表（`base_dic`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_base_dic_full`

| 字段 | 说明 |
|------|------|
| `dic_code` | 编号 |
| `dic_name` | 编码名称 |
| `parent_code` | 父编号 |
| `create_time` | 创建日期 |
| `operate_time` | 修改日期 |

### 5.35 省份表（`base_province`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_base_province_full`

| 字段 | 说明 |
|------|------|
| `id` | 省份ID |
| `name` | 省份名称 |
| `region_id` | 地区ID |
| `area_code` | 行政区位码 |
| `iso_code` | 旧版国际标准地区编码 |
| `iso_3166_2` | 新版国际标准地区编码 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

### 5.36 地区表（`base_region`）

> 同步策略：**全量** ｜ 通道：DataX 每日同步 ｜ ODS：`ods_base_region_full`

| 字段 | 说明 |
|------|------|
| `id` | 地区ID |
| `region_name` | 地区名称 |
| `create_time` | 创建时间 |
| `operate_time` | 修改时间 |

---

## 使用建议

- 查某个指标用哪个字段：先看 [07-metrics-and-bi.md](07-metrics-and-bi.md) 的指标口径，再回本字典确认源字段。
- 新增业务表：按 [03-layering-spec.md](03-layering-spec.md) 命名，补 ODS 建表、DataX/Maxwell 配置与本字典条目。
- 字段含义以业务系统为准；若业务库字段变更，需同步更新 ODS/DWD SQL 与本文档。
