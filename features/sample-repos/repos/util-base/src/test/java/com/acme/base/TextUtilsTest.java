package com.acme.base;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

class TextUtilsTest {

    @Test
    void spacesAreBlank() {
        assertTrue(TextUtils.isBlank(null));
        assertTrue(TextUtils.isBlank(""));
        assertTrue(TextUtils.isBlank("  "));
        assertFalse(TextUtils.isBlank(" a "));
    }
}
