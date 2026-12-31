package com.acme.spring;

import org.springframework.util.StringUtils;

public final class TextUtils {

    private TextUtils() {
    }

    public static boolean isBlank(String text) {
        return !StringUtils.hasLength(text);
    }
}
