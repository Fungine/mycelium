package com.acme.orders;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.acme.orders.order.internal.OrderStore;
import java.sql.DriverManager;
import org.junit.jupiter.api.Test;

// needs a database, and runs only with the profile integration-tests
class OrderStoreIT {

    @Test
    void storesAnOrder() throws Exception {
        try (var db = DriverManager.getConnection(System.getenv("ORDERS_DB_URL"))) {
            assertEquals(1, new OrderStore().save(db, "A-1"));
        }
    }
}
