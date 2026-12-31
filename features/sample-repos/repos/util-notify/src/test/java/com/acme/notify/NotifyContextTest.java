package com.acme.notify;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertSame;

import org.junit.jupiter.api.Test;
import org.springframework.context.support.ClassPathXmlApplicationContext;

class NotifyContextTest {

    static final ClassPathXmlApplicationContext CONTEXT = new ClassPathXmlApplicationContext("notify-context.xml");

    @Test
    void theImportedFileReplacesTheRateLimiter() {
        assertEquals(10, CONTEXT.getBean(RateLimiter.class).perMinute());
    }

    @Test
    void twoBeansNeedEachOther() {
        var service = CONTEXT.getBean(TradingNotificationService.class);
        assertSame(service, service.auditClient().notificationService());
    }

    @Test
    void theMaskExistsOnlyInXml() {
        assertNotNull(CONTEXT.getBean("messageMask"));
    }
}
