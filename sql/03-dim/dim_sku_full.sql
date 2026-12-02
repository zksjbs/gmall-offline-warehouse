-- =============================================================================
-- 文件：sql/03-dim/dim_sku_full.sql
-- 层级：DIM 维度层
-- 包含：dim_sku_full
-- 依赖：ODS 对应业务全量表
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_sku_full ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_sku_full
(
`id`                   STRING COMMENT 'SKU_ID',
`price`                DECIMAL(16, 2) COMMENT '商品价格',
`sku_name`             STRING COMMENT '商品名称',
`sku_desc`             STRING COMMENT '商品描述',
`weight`               DECIMAL(16, 2) COMMENT '重量',
`is_sale`              BOOLEAN COMMENT '是否在售',
`spu_id`               STRING COMMENT 'SPU编号',
`spu_name`             STRING COMMENT 'SPU名称',
`category3_id`         STRING COMMENT '三级品类ID',
`category3_name`       STRING COMMENT '三级品类名称',
`category2_id`         STRING COMMENT '二级品类id',
`category2_name`       STRING COMMENT '二级品类名称',
`category1_id`         STRING COMMENT '一级品类ID',
`category1_name`       STRING COMMENT '一级品类名称',
`tm_id`                  STRING COMMENT '品牌ID',
`tm_name`               STRING COMMENT '品牌名称',
`sku_attr_values`      ARRAY<STRUCT<attr_id :STRING,
value_id :STRING,
attr_name :STRING,
value_name:STRING>> COMMENT '平台属性',
`sku_sale_attr_values` ARRAY<STRUCT<sale_attr_id :STRING,
sale_attr_value_id :STRING,
sale_attr_name :STRING,
sale_attr_value_name:STRING>> COMMENT '销售属性',
`create_time`          STRING COMMENT '创建时间'
) COMMENT '商品维度表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dim_sku_full partition(dt='${do_date}')
select
sku.id,
sku.price,
sku.sku_name,
sku.sku_desc,
sku.weight,
sku.is_sale,
sku.spu_id,
spu.spu_name,
sku.category3_id,
c3.name,
c3.category2_id,
c2.name,
c2.category1_id,
c1.name,
sku.tm_id,
tm.tm_name,
attr.attrs,
sale_attr.sale_attrs,
sku.create_time
from sku
left join spu on sku.spu_id=spu.id
left join c3 on sku.category3_id=c3.id
left join c2 on c3.category2_id=c2.id
left join c1 on c2.category1_id=c1.id
left join tm on sku.tm_id=tm.id
left join attr on sku.id=attr.sku_id
left join sale_attr on sku.id=sale_attr.sku_id;
