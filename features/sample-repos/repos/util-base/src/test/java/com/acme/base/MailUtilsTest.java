package com.acme.base;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

class MailUtilsTest {

    @Test
    void blankIsNoAddress() {
        assertFalse(MailUtils.isAddress(" "));
        assertTrue(MailUtils.isAddress("a@example.invalid"));
    }
}
