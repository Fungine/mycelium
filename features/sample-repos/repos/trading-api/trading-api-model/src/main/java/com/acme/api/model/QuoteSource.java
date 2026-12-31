package com.acme.api.model;

public interface QuoteSource {
    Quote quote(String symbol);
}
