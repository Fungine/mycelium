package com.acme.orders.order;

import com.acme.spring.TextUtils;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
public class OrderService {

    @Value("#{priceFormatter.currency()}")
    String currency;

    public String place(String customer) {
        if (TextUtils.isBlank(customer)) {
            throw new IllegalArgumentException("A customer is needed");
        }
        return "Order for " + customer + " in " + currency;
    }
}
