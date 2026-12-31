package com.acme.orders;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.acme.orders.billing.PriceFormatter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest
class OrdersApplicationTest {

    @Autowired
    PriceFormatter formatter;

    @Test
    void theOldXmlFileReplacesTheJavaBean() {
        assertEquals("xml", formatter.origin());
    }

    @Test
    void bootSettingsBeatTheOldFile() {
        assertEquals("EUR", formatter.currency());
    }
}
