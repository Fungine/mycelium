package com.acme.orders.billing;

import com.acme.base.SecurityUtils;
import com.acme.orders.order.internal.OrderStore;
import org.springframework.stereotype.Service;

@Service
public class InvoiceService {

    private final OrderStore store;

    public InvoiceService(OrderStore store) {
        this.store = store;
    }

    public String invoice(String account) {
        return "Invoice for account " + SecurityUtils.mask(account);
    }
}
