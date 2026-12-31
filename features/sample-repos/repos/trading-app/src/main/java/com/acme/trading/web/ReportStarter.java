package com.acme.trading.web;

import java.util.function.Supplier;
import org.springframework.context.ApplicationContext;

public class ReportStarter {

    public static String start(ApplicationContext context) {
        return (String) ((Supplier<?>) context.getBean("tradeReport")).get();
    }
}
