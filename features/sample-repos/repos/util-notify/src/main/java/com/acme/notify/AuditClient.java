package com.acme.notify;

public class AuditClient {

    private TradingNotificationService notificationService;

    public void setNotificationService(TradingNotificationService notificationService) {
        this.notificationService = notificationService;
    }

    public TradingNotificationService notificationService() {
        return notificationService;
    }
}
