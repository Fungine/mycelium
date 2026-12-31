package com.acme.trading.dao;

import com.acme.api.model.Quote;
import com.acme.api.soap.QuotePort;

public class QuoteClient {

    private final QuotePort port;

    public QuoteClient(QuotePort port) {
        this.port = port;
    }

    public Quote quote(String symbol) {
        return new Quote(symbol, port.getQuote(symbol));
    }
}
