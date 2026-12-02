-- =============================================================================
-- 文件：sql/02-dwd/dwd_user_register_inc.sql
-- 层级：DWD 明细数据层
-- 包含：dwd_user_register_inc
-- 依赖：ODS 层对应日志表/业务表 + DIM 维度表
-- 执行：scripts/hive/run_sql.sh 02-dwd <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dwd_user_register_inc ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dwd_user_register_inc
(
`user_id`          STRING COMMENT '用户ID',
`date_id`          STRING COMMENT '日期ID',
`create_time`     STRING COMMENT '注册时间',
`channel`          STRING COMMENT '应用下载渠道',
`province_id`     STRING COMMENT '省份ID',
`version_code`    STRING COMMENT '应用版本',
`mid_id`           STRING COMMENT '设备ID',
`brand`            STRING COMMENT '设备品牌',
`model`            STRING COMMENT '设备型号',
`operate_system` STRING COMMENT '设备操作系统'
) COMMENT '用户域用户注册事务事实表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwd_user_register_inc partition(dt)
select
ui.user_id,
date_format(create_time,'yyyy-MM-dd') date_id,
create_time,
channel,
province_id,
version_code,
mid_id,
brand,
model,
operate_system,
date_format(create_time,'yyyy-MM-dd')
from
(
select
data.id user_id,
data.create_time
from ods_user_info_inc
where dt='${do_date}'
and type='bootstrap-insert'
)ui
left join
(
select
common.ar province_id,
common.ba brand,
common.ch channel,
common.md model,
common.mid mid_id,
common.os operate_system,
common.uid user_id,
common.vc version_code
from ods_log_inc
where dt='${do_date}'
and page.page_id='register'
and common.uid is not null
)log
on ui.user_id=log.user_id;
