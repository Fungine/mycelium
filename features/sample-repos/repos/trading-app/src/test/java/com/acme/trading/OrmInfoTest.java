package com.acme.trading;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.acme.trading.dao.OrmInfo;
import org.junit.jupiter.api.Test;

class OrmInfoTest {

    @Test
    void theHeldBackVersionIsUsed() {
        assertEquals("7.1.36.Final", OrmInfo.version());
    }
}
