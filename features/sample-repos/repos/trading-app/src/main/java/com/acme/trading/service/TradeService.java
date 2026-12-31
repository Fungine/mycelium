package com.acme.trading.service;

import com.acme.api.model.Quote;
import com.acme.base.TextUtils;
import com.acme.notify.TradingNotificationService;
import java.math.BigDecimal;

public class TradeService {

    private final TradingNotificationService notifications;
    private final String title;

    public TradeService(TradingNotificationService notifications, String title) {
        this.notifications = notifications;
        this.title = title;
    }

    public String confirm(String text) {
        if (TextUtils.isBlank(text)) {
            throw new IllegalArgumentException("The text is blank");
        }
        return title + ": " + notifications.notifyTrade(text);
    }

    // the sample has no source for quotes
    public Quote quote(String symbol) {
        return new Quote(symbol, BigDecimal.TEN);
    }
}
