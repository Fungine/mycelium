package com.acme.trading;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.acme.trading.service.TradeService;
import com.acme.trading.web.TradeController;
import org.junit.jupiter.api.Test;

class TradeControllerTest {

    @Test
    void passesTheTextOn() {
        var service = mock(TradeService.class);
        when(service.confirm("T-1")).thenReturn("done");
        assertEquals("done", new TradeController(service).notifyTrade("T-1"));
    }
}
