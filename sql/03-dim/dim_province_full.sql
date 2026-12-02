-- =============================================================================
-- 文件：sql/03-dim/dim_province_full.sql
-- 层级：DIM 维度层
-- 包含：dim_province_full
-- 依赖：ODS 对应业务全量表
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_province_full ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_province_full
(
`id`              STRING COMMENT '省份ID',
`province_name` STRING COMMENT '省份名称',
`area_code`     STRING COMMENT '地区编码',
`iso_code`      STRING COMMENT '旧版国际标准地区编码，供可视化使用',
`iso_3166_2`    STRING COMMENT '新版国际标准地区编码，供可视化使用',
`region_id`     STRING COMMENT '地区ID',
`region_name`   STRING COMMENT '地区名称'
) COMMENT '地区维度表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dim_province_full partition(dt='${do_date}')
select
province.id,
province.name,
province.area_code,
province.iso_code,
province.iso_3166_2,
region_id,
region_name
from
(
select
id,
name,
region_id,
area_code,
iso_code,
iso_3166_2
from ods_base_province_full
where dt='${do_date}'
)province
left join
(
select
id,
region_name
from ods_base_region_full
where dt='${do_date}'
)region
on province.region_id=region.id;
