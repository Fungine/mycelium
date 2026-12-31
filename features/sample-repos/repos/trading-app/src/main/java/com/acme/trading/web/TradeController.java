package com.acme.trading.web;

import com.acme.trading.service.TradeService;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class TradeController {

    private final TradeService tradeService;

    public TradeController(TradeService tradeService) {
        this.tradeService = tradeService;
    }

    @PostMapping("/api/trading/notify")
    public String notifyTrade(@RequestBody String text) {
        return tradeService.confirm(text);
    }
}
