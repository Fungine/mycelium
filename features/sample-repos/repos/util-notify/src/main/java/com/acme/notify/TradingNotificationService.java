package com.acme.notify;

import com.acme.base.TextUtils;

public class TradingNotificationService {

    private AuditClient auditClient;
    private MailSender mailSender;
    private RateLimiter rateLimiter;

    public void setAuditClient(AuditClient auditClient) {
        this.auditClient = auditClient;
    }

    public void setMailSender(MailSender mailSender) {
        this.mailSender = mailSender;
    }

    public void setRateLimiter(RateLimiter rateLimiter) {
        this.rateLimiter = rateLimiter;
    }

    public AuditClient auditClient() {
        return auditClient;
    }

    public String notifyTrade(String text) {
        if (TextUtils.isBlank(text)) {
            throw new IllegalArgumentException("The text is blank");
        }
        return text;
    }
}
