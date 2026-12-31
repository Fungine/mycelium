package com.acme.orders.delivery;

import com.acme.spring.TextUtils;

public record DeliveryNote(String text) {

    public boolean isPresent() {
        return !TextUtils.isBlank(text);
    }
}
