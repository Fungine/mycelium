package com.acme.orders;

import static org.junit.jupiter.api.Assertions.assertThrows;

import com.acme.orders.order.OrderService;
import org.junit.jupiter.api.Test;

class OrderServiceTest {

    @Test
    void aCustomerIsNeeded() {
        assertThrows(IllegalArgumentException.class, () -> new OrderService().place(""));
    }
}
