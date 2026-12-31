package com.acme.base;

public class MaskingFormatter {

    public String format(String text) {
        return SecurityUtils.mask(text);
    }
}
