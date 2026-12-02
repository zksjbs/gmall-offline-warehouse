package com.atguigu.gmall.flume.interceptor;

import com.alibaba.fastjson.JSONObject;
import org.apache.flume.Context;
import org.apache.flume.Event;
import org.apache.flume.interceptor.Interceptor;

import java.nio.charset.StandardCharsets;
import java.util.Iterator;
import java.util.List;
import java.util.Map;

/**
 * 业务数据通道拦截器：
 * 1) Maxwell 输出的 ts 单位为秒，HDFSSink 要求毫秒，需要 * 1000；
 * 2) 把 table 字段写入 tableName header，供 HDFSSink 按表分目录。
 */
public class TimestampAndTableNameInterceptor implements Interceptor {

    private static final String HEADER_TIMESTAMP = "timestamp";
    private static final String HEADER_TABLE = "tableName";

    @Override
    public void initialize() { }

    @Override
    public Event intercept(Event event) {
        Map<String, String> headers = event.getHeaders();
        try {
            String log = new String(event.getBody(), StandardCharsets.UTF_8);
            JSONObject json = JSONObject.parseObject(log);
            Long ts = json.getLong("ts");
            String table = json.getString("table");
            if (ts == null || table == null || table.isEmpty()) {
                return null;
            }
            headers.put(HEADER_TIMESTAMP, String.valueOf(ts * 1000L));
            headers.put(HEADER_TABLE, table);
            return event;
        } catch (Exception e) {
            return null;
        }
    }

    @Override
    public List<Event> intercept(List<Event> events) {
        Iterator<Event> it = events.iterator();
        while (it.hasNext()) {
            if (intercept(it.next()) == null) {
                it.remove();
            }
        }
        return events;
    }

    @Override
    public void close() { }

    public static class Builder implements Interceptor.Builder {
        @Override
        public Interceptor build() { return new TimestampAndTableNameInterceptor(); }
        @Override
        public void configure(Context context) { }
    }
}
