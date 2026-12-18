package com.acme.trading;

import com.acme.notify.TradingNotificationService;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class TradeControllerTest {
    @InjectMocks TradeController controller;
    @Mock TradingNotificationService notificationService;
}
