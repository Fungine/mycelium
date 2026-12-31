package com.acme.trading;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.acme.trading.service.BatchSettings;
import org.junit.jupiter.api.Test;

class BatchSettingsTest {

    @Test
    void isReadWithoutSpring() {
        assertEquals(50, BatchSettings.size());
    }
}
