package com.acme.notify;

public class TradingNotificationService {
    private final AuditClient auditClient;
    private final NewRateLimiter rateLimiter;

    public TradingNotificationService(AuditClient auditClient, NewRateLimiter rateLimiter) {
        this.auditClient = auditClient;
        this.rateLimiter = rateLimiter;
    }

    public static class Formatter {
    }
}
