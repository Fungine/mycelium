package com.acme.base;

public final class SecurityUtils {

    private SecurityUtils() {
    }

    public static String mask(String text) {
        return text == null ? null : "*".repeat(text.length());
    }
}
