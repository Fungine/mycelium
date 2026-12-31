package com.acme.api.soap;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class GeneratedCodeTest {
    @Test
    void thePortComesFromTheWsdl() {
        assertEquals("getQuote", QuotePort.class.getDeclaredMethods()[0].getName());
    }
}
