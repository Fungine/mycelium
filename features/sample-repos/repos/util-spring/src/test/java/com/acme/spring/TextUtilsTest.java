package com.acme.spring;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

public class TextUtilsTest {

    @Test
    public void spacesAreNotBlank() {
        assertTrue(TextUtils.isBlank(null));
        assertTrue(TextUtils.isBlank(""));
        assertFalse(TextUtils.isBlank("  "));
    }
}
