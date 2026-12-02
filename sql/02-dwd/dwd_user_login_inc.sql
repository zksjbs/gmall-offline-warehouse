-- =============================================================================
-- 文件：sql/02-dwd/dwd_user_login_inc.sql
-- 层级：DWD 明细数据层
-- 包含：dwd_user_login_inc
-- 依赖：ODS 层对应日志表/业务表 + DIM 维度表
-- 执行：scripts/hive/run_sql.sh 02-dwd <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dwd_user_login_inc ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dwd_user_login_inc
(
`user_id`         STRING COMMENT '用户ID',
`date_id`         STRING COMMENT '日期ID',
`login_time`     STRING COMMENT '登录时间',
`channel`         STRING COMMENT '应用下载渠道',
`province_id`    STRING COMMENT '省份ID',
`version_code`   STRING COMMENT '应用版本',
`mid_id`          STRING COMMENT '设备ID',
`brand`           STRING COMMENT '设备品牌',
`model`           STRING COMMENT '设备型号',
`operate_system` STRING COMMENT '设备操作系统'
) COMMENT '用户域用户登录事务事实表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dwd_user_login_inc partition (dt = '${do_date}')
select user_id,
date_format(from_utc_timestamp(ts, 'GMT+8'), 'yyyy-MM-dd')          date_id,
date_format(from_utc_timestamp(ts, 'GMT+8'), 'yyyy-MM-dd HH:mm:ss') login_time,
channel,
province_id,
version_code,
mid_id,
brand,
model,
operate_system
from (
select user_id,
channel,
province_id,
version_code,
mid_id,
brand,
model,
operate_system,
ts
from (select common.uid user_id,
common.ch  channel,
common.ar  province_id,
common.vc  version_code,
common.mid mid_id,
common.ba  brand,
common.md  model,
common.os  operate_system,
ts,
row_number() over (partition by common.sid order by ts) rn
from ods_log_inc
where dt = '${do_date}'
and page is not null
and common.uid is not null) t1
where rn = 1
) t2;
