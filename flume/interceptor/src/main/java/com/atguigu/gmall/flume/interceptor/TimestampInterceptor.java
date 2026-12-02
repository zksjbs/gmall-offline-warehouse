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
 * 解决零点漂移：用日志体中的 ts（业务发生时间）覆盖 event header 的 timestamp，
 * HDFSSink 依据该 header 生成 %Y-%m-%d 目录，保证日志落在正确的业务日期分区。
 */
public class TimestampInterceptor implements Interceptor {

    private static final String HEADER_TIMESTAMP = "timestamp";
    private static final String FIELD_TS = "ts";

    @Override
    public void initialize() { }

    @Override
    public Event intercept(Event event) {
        Map<String, String> headers = event.getHeaders();
        try {
            String log = new String(event.getBody(), StandardCharsets.UTF_8);
            JSONObject json = JSONObject.parseObject(log);
            String ts = json.getString(FIELD_TS);
            if (ts == null || ts.isEmpty()) {
                return null;
            }
            headers.put(HEADER_TIMESTAMP, ts);
            return event;
        } catch (Exception e) {
            // 解析失败直接丢弃，避免脏数据进入 HDFS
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
        public Interceptor build() { return new TimestampInterceptor(); }
        @Override
        public void configure(Context context) { }
    }
}
