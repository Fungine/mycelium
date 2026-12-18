package com.acme.trading;

import com.acme.notify.TradingNotificationService;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/trading")
public class TradeController {
    private final TradingNotificationService notificationService;
    private final TradingNotificationService.Formatter formatter = new TradingNotificationService.Formatter();

    public TradeController(TradingNotificationService notificationService) {
        this.notificationService = notificationService;
    }

    @PostMapping("/notify")
    public void notifyTrade() {
    }
}
