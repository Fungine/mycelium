package com.acme.trading;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verifyNoInteractions;

import com.acme.notify.TradingNotificationService;
import com.acme.trading.service.TradeService;
import org.junit.jupiter.api.Test;

class TradeServiceTest {

    @Test
    void blankTextIsRefused() {
        var notifications = mock(TradingNotificationService.class);
        var service = new TradeService(notifications, "Trades");
        assertThrows(IllegalArgumentException.class, () -> service.confirm("  "));
        verifyNoInteractions(notifications);
    }
}
