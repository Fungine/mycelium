package com.acme.api.model;

import java.math.BigDecimal;

public record Quote(String symbol, BigDecimal price) {
}
