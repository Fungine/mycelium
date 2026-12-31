package com.acme.trading;

import static org.junit.jupiter.api.Assertions.assertThrows;

import com.acme.notify.TradingNotificationService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;

@SpringJUnitConfig(locations = "classpath:notify-context.xml")
class NotifyFlowXmlIT {

    @Autowired
    TradingNotificationService service;

    @Test
    void blankTextIsRefused() {
        assertThrows(IllegalArgumentException.class, () -> service.notifyTrade("  "));
    }
}
