package com.acme.trading.service;

import java.util.function.Supplier;

public class TradeReport implements Supplier<String> {

    private final String title;

    public TradeReport(String title) {
        this.title = title;
    }

    @Override
    public String get() {
        return title;
    }
}
