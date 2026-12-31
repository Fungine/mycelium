package com.acme.api.open;

// The price is a string on purpose: outsiders depend on this format.
public record PublicQuote(String symbol, String price) {
}
