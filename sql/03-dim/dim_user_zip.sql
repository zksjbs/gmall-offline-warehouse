-- =============================================================================
-- 文件：sql/03-dim/dim_user_zip.sql
-- 层级：DIM 维度层
-- 包含：dim_user_zip
-- 依赖：ODS 对应业务表；dim_user_zip 需先执行首日装载
-- 执行：scripts/hive/run_sql.sh 03-dim <文件名> <do_date>
-- 参数：${do_date} 业务日期 yyyy-MM-dd；${db} Hive 数据库（由 run_sql.sh 注入）
-- 规范：CREATE TABLE IF NOT EXISTS + INSERT OVERWRITE，同一天可重复执行
-- =============================================================================
USE ${db};


-- ---------- dim_user_zip ----------
CREATE EXTERNAL TABLE IF NOT EXISTS dim_user_zip
(
`id`           STRING COMMENT '用户ID',
`name`         STRING COMMENT '用户姓名',
`phone_num`    STRING COMMENT '手机号码',
`email`        STRING COMMENT '邮箱',
`user_level`   STRING COMMENT '用户等级',
`birthday`     STRING COMMENT '生日',
`gender`       STRING COMMENT '性别',
`create_time`  STRING COMMENT '创建时间',
`operate_time` STRING COMMENT '操作时间',
`start_date`   STRING COMMENT '开始日期',
`end_date`     STRING COMMENT '结束日期'
) COMMENT '用户维度表'
PARTITIONED BY (`dt` STRING)
STORED AS ORC
TBLPROPERTIES ('orc.compress'='SNAPPY');

INSERT OVERWRITE TABLE dim_user_zip partition (dt = '9999-12-31')
select data.id,
concat(substr(data.name, 1, 1), '*')                name,
if(data.phone_num regexp '^(13[0-9]|14[01456879]|15[0-35-9]|16[2567]|17[0-8]|18[0-9]|19[0-35-9])\\d{8}$',
concat(substr(data.phone_num, 1, 3), '*'), null) phone_num,
if(data.email regexp '^[a-zA-Z0-9_-]+@[a-zA-Z0-9_-]+(\\.[a-zA-Z0-9_-]+)+$',
concat('*@', split(data.email, '@')[1]), null)   email,
data.user_level,
data.birthday,
data.gender,
data.create_time,
data.operate_time,
'${do_date}'                                        start_date,
'9999-12-31'                                        end_date
from ods_user_info_inc
where dt = '${do_date}'
and type = 'bootstrap-insert';
