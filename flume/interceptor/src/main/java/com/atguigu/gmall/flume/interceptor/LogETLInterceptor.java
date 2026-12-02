package com.atguigu.gmall.flume.interceptor;

import org.apache.flume.Context;
import org.apache.flume.Event;
import org.apache.flume.interceptor.Interceptor;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

/**
 * 采集端 ETL 拦截器：过滤掉非 JSON 的脏日志，避免污染 Kafka。
 */
public class LogETLInterceptor implements Interceptor {

    @Override
    public void initialize() { }

    @Override
    public Event intercept(Event event) {
        byte[] body = event.getBody();
        if (body == null || body.length == 0) {
            return null;
        }
        String log = new String(body, StandardCharsets.UTF_8).trim();
        // 只保留最基础的 JSON 结构校验，完整解析交给下游
        if (!log.startsWith("{") || !log.endsWith("}")) {
            return null;
        }
        return event;
    }

    @Override
    public List<Event> intercept(List<Event> events) {
        List<Event> out = new ArrayList<>(events.size());
        for (Event e : events) {
            Event r = intercept(e);
            if (r != null) {
                out.add(r);
            }
        }
        return out;
    }

    @Override
    public void close() { }

    public static class Builder implements Interceptor.Builder {
        @Override
        public Interceptor build() { return new LogETLInterceptor(); }
        @Override
        public void configure(Context context) { }
    }
}
