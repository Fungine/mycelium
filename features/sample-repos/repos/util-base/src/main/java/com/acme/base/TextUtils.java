package com.acme.base;

public final class TextUtils {

    private TextUtils() {
    }

    public static boolean isBlank(String text) {
        return text == null || text.isBlank();
    }

    public static String shorten(String text, int length) {
        return text == null || text.length() <= length ? text : text.substring(0, length);
    }
}
